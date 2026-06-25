-- PLCC 프로모션 타겟 추출 및 정산 시뮬레이션
-- Engine: DuckDB | Data: Sparkov Simulated Credit Card Transactions

-- [1] 기본 테이블 (transactions)
-- parquet에서 직접 로드 (DuckDB)
-- CREATE TABLE transactions AS
-- SELECT * FROM read_parquet('data/processed/transactions.parquet');

/*
컬럼 구조:
  trans_date_trans_time  TIMESTAMP   -- 거래 일시
  cc_num                 BIGINT      -- 카드 번호 (고객 식별자)
  merchant               VARCHAR     -- 가맹점명
  category               VARCHAR     -- 원본 카테고리
  amt                    FLOAT       -- 거래 금액 ($)
  gender                 VARCHAR     -- 성별
  city, state            VARCHAR     -- 지역
  city_pop               INT         -- 도시 인구
  job                    VARCHAR     -- 직업
  dob                    DATE        -- 생년월일
  is_fraud               TINYINT     -- 부정거래 여부 (1=사기)
  plcc_category          VARCHAR     -- PLCC 매핑 카테고리
  is_plcc_merchant       TINYINT     -- PLCC 제휴 가맹점 여부
  trans_year             SMALLINT    -- 거래 연도
  trans_month            TINYINT     -- 거래 월
  trans_ym               VARCHAR     -- 거래 연월 (YYYY-MM)
  age                    TINYINT     -- 고객 나이
*/