-- [4] 프로모션 수혜 대상 추출
-- 조건:
--   A. PLCC 제휴 가맹점 월 3회 이상 이용
--   B. PLCC 유효 이용금액 $100 이상 (부정거래 제외)
--   C. 해당 월 부정거래 0건

CREATE OR REPLACE VIEW v_promo_target AS
SELECT
    m.cc_num,
    m.trans_ym,
    m.plcc_tx_count,
    ROUND(m.plcc_valid_amt, 2)          AS plcc_valid_amt,
    m.fraud_count,
    -- 캐시백 등급 (정산 기준)
    CASE
        WHEN m.plcc_valid_amt >= 500 THEN 'GOLD'
        WHEN m.plcc_valid_amt >= 200 THEN 'SILVER'
        ELSE                              'BASIC'
    END                                  AS promo_grade,
    -- 캐시백 금액 시뮬레이션
    CASE
        WHEN m.plcc_valid_amt >= 500 THEN ROUND(m.plcc_valid_amt * 0.05, 2)  -- 5%
        WHEN m.plcc_valid_amt >= 200 THEN ROUND(m.plcc_valid_amt * 0.03, 2)  -- 3%
        ELSE                              ROUND(m.plcc_valid_amt * 0.01, 2)  -- 1%
    END                                  AS cashback_amt
FROM v_monthly_customer m
WHERE
    m.plcc_tx_count  >= 3       -- 조건 A: 월 3회 이상
    AND m.plcc_valid_amt >= 100 -- 조건 B: $100 이상
    AND m.fraud_count    = 0    -- 조건 C: 부정거래 없음
;

-- [5] 월별 프로모션 현황 요약

CREATE OR REPLACE VIEW v_promo_monthly_summary AS
SELECT
    trans_ym,
    COUNT(*)                        AS target_customer_cnt,
    SUM(plcc_valid_amt)             AS total_plcc_amt,
    SUM(cashback_amt)               AS total_cashback,
    ROUND(SUM(cashback_amt)
        / NULLIF(SUM(plcc_valid_amt),0) * 100, 2) AS cashback_rate_pct,
    COUNT(CASE WHEN promo_grade = 'GOLD'   THEN 1 END) AS gold_cnt,
    COUNT(CASE WHEN promo_grade = 'SILVER' THEN 1 END) AS silver_cnt,
    COUNT(CASE WHEN promo_grade = 'BASIC'  THEN 1 END) AS basic_cnt
FROM v_promo_target
GROUP BY trans_ym
ORDER BY trans_ym;