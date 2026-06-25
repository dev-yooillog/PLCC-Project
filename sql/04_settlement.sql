-- 정산 테이블 생성
-- 월별 고객별 캐시백 지급 내역 확정

CREATE OR REPLACE TABLE t_settlement AS
SELECT
    ROW_NUMBER() OVER (ORDER BY trans_ym, cc_num) AS settlement_id,
    p.cc_num,
    p.trans_ym                          AS settlement_ym,
    p.promo_grade,
    p.plcc_tx_count,
    p.plcc_valid_amt,
    p.cashback_amt,
    -- 지급 상태 (실무: 익월 지급)
    'PENDING'                           AS payment_status,
    CURRENT_TIMESTAMP                   AS created_at
FROM v_promo_target p;

-- 정산 이상 탐지
-- 비정상 고액 캐시백 건 플래그

CREATE OR REPLACE VIEW v_settlement_anomaly AS
WITH stats AS (
    SELECT
        AVG(cashback_amt)    AS mean_cb,
        STDDEV(cashback_amt) AS std_cb
    FROM t_settlement
)
SELECT
    s.*,
    ROUND((s.cashback_amt - st.mean_cb) / NULLIF(st.std_cb, 0), 2) AS z_score,
    CASE
        WHEN ABS((s.cashback_amt - st.mean_cb) / NULLIF(st.std_cb, 0)) > 3
        THEN 'ANOMALY'
        ELSE 'NORMAL'
    END AS anomaly_flag
FROM t_settlement s
CROSS JOIN stats st
ORDER BY z_score DESC;