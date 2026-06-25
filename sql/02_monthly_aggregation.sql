-- [2] 월별 고객 이용 집계 뷰
-- 목적: 프로모션 대상 추출을 위한 기준 테이블

CREATE OR REPLACE VIEW v_monthly_customer AS
SELECT
    cc_num,
    trans_ym,
    trans_year,
    trans_month,
    -- 이용 집계
    COUNT(*)                                        AS tx_count,        -- 총 거래 건수
    SUM(amt)                                        AS total_amt,       -- 총 이용금액
    AVG(amt)                                        AS avg_amt,         -- 평균 거래금액
    MAX(amt)                                        AS max_amt,         -- 최대 거래금액
    -- PLCC 제휴 가맹점 한정
    SUM(CASE WHEN is_plcc_merchant = 1 THEN 1 ELSE 0 END)       AS plcc_tx_count,
    SUM(CASE WHEN is_plcc_merchant = 1 THEN amt ELSE 0 END)     AS plcc_amt,
    -- 부정거래 제외 이용금액
    SUM(CASE WHEN is_fraud = 0 AND is_plcc_merchant = 1
             THEN amt ELSE 0 END)                   AS plcc_valid_amt,
    -- 카테고리별 이용금액
    SUM(CASE WHEN plcc_category = '식음료'       THEN amt ELSE 0 END) AS amt_food,
    SUM(CASE WHEN plcc_category = '쇼핑'         THEN amt ELSE 0 END) AS amt_shopping,
    SUM(CASE WHEN plcc_category = '라이프스타일' THEN amt ELSE 0 END) AS amt_lifestyle,
    SUM(CASE WHEN plcc_category = '엔터테인먼트' THEN amt ELSE 0 END) AS amt_entertainment,
    -- 부정거래 건수
    SUM(is_fraud)                                   AS fraud_count
FROM transactions
GROUP BY cc_num, trans_ym, trans_year, trans_month;

-- [3] 전체 고객 기본 정보

CREATE OR REPLACE VIEW v_customer_base AS
SELECT
    cc_num,
    MAX(first)    AS first_name,
    MAX(last)     AS last_name,
    MAX(gender)   AS gender,
    MAX(city)     AS city,
    MAX(state)    AS state,
    MAX(job)      AS job,
    MAX(age)      AS age,
    -- 전체 기간 집계
    COUNT(*)                                        AS total_tx,
    SUM(amt)                                        AS total_amt,
    SUM(CASE WHEN is_plcc_merchant = 1 THEN amt ELSE 0 END) AS total_plcc_amt,
    MIN(trans_date_trans_time)                      AS first_tx_date,
    MAX(trans_date_trans_time)                      AS last_tx_date
FROM transactions
GROUP BY cc_num;