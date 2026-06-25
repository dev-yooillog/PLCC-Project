# 🏦 PLCC 고객 프로모션 타겟 추출 및 정산 시뮬레이션

> 신용카드 거래 데이터 기반 PLCC 가맹점 고객 분석 · 프로모션 수혜 대상 추출 · 정산 자동화 시뮬레이션

---

## 프로젝트 소개

### 프로젝트명
**PLCC 고객 프로모션 타겟 추출 및 정산 시뮬레이션**

### 부제
카드 거래 데이터로 구현하는 프로모션 운영 자동화 파이프라인

### 개요
PLCC(Private Label Credit Card) 운영 실무의 핵심인 **고객 데이터 추출 · 프로모션 정산 · 이상 탐지**를  
시뮬레이션 신용카드 거래 데이터(185만 건)를 활용해 end-to-end 파이프라인으로 구현한 프로젝트.  
SQL 기반 수혜 대상 추출, RFM 세그먼트 분석, K-Means 클러스터링, 정산 자동화까지 전 과정을 직접 설계·구현.

| 항목 | 내용 |
|---|---|
| **개발 인원** | 1인 (개인 프로젝트) |
| **기여도** | 100% |
| **개발 기간** | 2025.06 (약 4주) |

### 기술 스택

| 구분 | 기술 |
|---|---|
| **언어** | Python 3.10, SQL |
| **데이터 처리** | pandas, numpy, pyarrow (Parquet) |
| **데이터베이스** | DuckDB (BigQuery 호환 SQL, 로컬 환경) |
| **분석 / ML** | scikit-learn (KMeans, StandardScaler, silhouette_score) |
| **시각화** | matplotlib, seaborn, Tableau, Power BI |

### 담당 역할
- 데이터 수집 · 전처리 · 파이프라인 설계 전담
- SQL 스키마 설계 및 프로모션 대상 추출 쿼리 작성
- RFM 분석 및 K-Means 클러스터링 구현
- 정산 시뮬레이션 및 이상 탐지 로직 설계
- Tableau / Power BI 대시보드 제작

---

## 1. 아키텍처

### 시스템 아키텍처 다이어그램

```
┌─────────────────────────────────────────────────────────────┐
│                        DATA LAYER                           │
│  fraudTrain.csv + fraudTest.csv  →  transactions.parquet    │
│  (700MB, 185만 건)                   (129MB, 82% 압축)       │
└───────────────────────┬─────────────────────────────────────┘
                        │
┌───────────────────────▼─────────────────────────────────────┐
│                      SQL LAYER (DuckDB)                      │
│  02_monthly_aggregation.sql  →  v_monthly_customer          │
│  03_promo_target.sql         →  v_promo_target              │
│                                 v_promo_monthly_summary      │
│  04_settlement.sql           →  t_settlement                │
│                                 v_settlement_anomaly         │
└───────────────────────┬─────────────────────────────────────┘
                        │
┌───────────────────────▼─────────────────────────────────────┐
│                    ANALYSIS LAYER (Python)                   │
│  02_eda.ipynb            EDA · 이상치 탐지 · 카테고리 분석   │
│  03_rfm_clustering.ipynb RFM 점수화 · K-Means 클러스터링    │
│  04_settlement.ipynb     정산 시뮬레이션 · 세그먼트 교차분석 │
└───────────────────────┬─────────────────────────────────────┘
                        │
┌───────────────────────▼─────────────────────────────────────┐
│                  DASHBOARD LAYER                             │
│  Tableau · Power BI  →  운영 현황 · 세그먼트 · 정산 리포트  │
└─────────────────────────────────────────────────────────────┘
```

### 주요 사용 서비스 및 선정 사유

| 서비스 | 선정 사유 |
|---|---|
| **DuckDB** | BigQuery 호환 SQL 문법 · Parquet 직접 쿼리 · 무료 로컬 환경 · 185만 건 처리 충분 |
| **Parquet (snappy)** | CSV 대비 82% 용량 절감 · 컬럼형 저장으로 집계 쿼리 속도 향상 |
| **scikit-learn KMeans** | 비지도 학습 기반 고객 군집화 · Elbow + Silhouette 최적 K 탐색 |
| **Tableau / Power BI** | 운영 담당자용 인터랙티브 대시보드 · 실무 친화적 시각화 |

---

## 2. 실험 | 흐름도

### 데이터 파이프라인 흐름도

```
[CSV 원본 2개]
fraudTrain.csv (129만건) + fraudTest.csv (55만건)
        │
        ▼
[01_preprocessing.py]
 · 병합 → 185만 건
 · dtype 최적화 (category, int8 등)
 · PLCC 카테고리 매핑 (14종 → 5그룹)
 · 파생 컬럼 생성 (trans_ym, age, is_plcc_merchant)
 · Parquet 저장 (129MB) + DuckDB 등록
        │
        ▼
[SQL - DuckDB]
 v_monthly_customer       ← 고객별 월별 집계
 v_promo_target           ← 프로모션 수혜 조건 필터링
 v_promo_monthly_summary  ← 월별 운영 현황
 t_settlement             ← 정산 확정 테이블
 v_settlement_anomaly     ← Z-score 이상 탐지
        │
        ▼
[02_eda.ipynb]
 · 결측치/중복 확인 → 없음
 · IQR 이상치 95,054건 (5.13%) → 플래그 처리
 · 월별 거래 트렌드 · PLCC 카테고리 분포
        │
        ▼
[03_rfm_clustering.ipynb]
 · RFM 점수화 (R/F/M 각 1~5점)
 · 5개 세그먼트 분류
 · K-Means K=4 (Elbow 기준)
        │
        ▼
[04_settlement.ipynb]
 · 세그먼트 × 정산 등급 교차 분석
 · 이상 정산 349건 탐지
        │
        ▼
[Tableau / Power BI 대시보드]
```

### 주요 프로세스 단계별 설명

**Step 1. PLCC 카테고리 매핑**
```python
plcc_map = {
    'food_dining': '식음료', 'grocery_pos': '식음료', 'grocery_net': '식음료',
    'shopping_pos': '쇼핑',  'shopping_net': '쇼핑',
    'personal_care': '라이프스타일', 'health_fitness': '라이프스타일',
    'entertainment': '엔터테인먼트', 'travel': '엔터테인먼트',
    'home': '기타', 'misc_pos': '기타', 'gas_transport': '기타',
}
df['plcc_category'] = df['category'].map(plcc_map)
df['is_plcc_merchant'] = df['plcc_category'].isin(['식음료','쇼핑','라이프스타일','엔터테인먼트']).astype('int8')
```

**Step 2. 프로모션 수혜 대상 추출 SQL**
```sql
CREATE OR REPLACE VIEW v_promo_target AS
SELECT
    cc_num, trans_ym,
    plcc_tx_count,
    plcc_valid_amt,
    CASE
        WHEN plcc_valid_amt >= 500 THEN 'GOLD'
        WHEN plcc_valid_amt >= 200 THEN 'SILVER'
        ELSE 'BASIC'
    END AS promo_grade,
    CASE
        WHEN plcc_valid_amt >= 500 THEN ROUND(plcc_valid_amt * 0.05, 2)
        WHEN plcc_valid_amt >= 200 THEN ROUND(plcc_valid_amt * 0.03, 2)
        ELSE                            ROUND(plcc_valid_amt * 0.01, 2)
    END AS cashback_amt
FROM v_monthly_customer
WHERE plcc_tx_count >= 3       -- 월 3회 이상
  AND plcc_valid_amt >= 100    -- 유효금액 $100 이상
  AND fraud_count = 0;         -- 부정거래 없음
```

**Step 3. RFM 점수화**
```python
df_rfm['R_score'] = pd.qcut(df_rfm['recency'], q=5, labels=False, duplicates='drop')
df_rfm['R_score'] = (df_rfm['R_score'].max() - df_rfm['R_score'] + 1).astype(int)
df_rfm['F_score'] = pd.qcut(df_rfm['frequency'].rank(method='first'), q=5, labels=[1,2,3,4,5]).astype(int)
df_rfm['M_score'] = pd.qcut(df_rfm['monetary'].rank(method='first'),  q=5, labels=[1,2,3,4,5]).astype(int)
df_rfm['RFM_score'] = df_rfm['R_score'] + df_rfm['F_score'] + df_rfm['M_score']
```

**Step 4. 이상 정산 탐지 (Z-score)**
```sql
WITH stats AS (
    SELECT AVG(cashback_amt) AS mean_cb, STDDEV(cashback_amt) AS std_cb
    FROM t_settlement
)
SELECT *,
    ROUND((cashback_amt - mean_cb) / NULLIF(std_cb, 0), 2) AS z_score,
    CASE WHEN ABS((cashback_amt - mean_cb) / NULLIF(std_cb, 0)) > 3
         THEN 'ANOMALY' ELSE 'NORMAL' END AS anomaly_flag
FROM t_settlement CROSS JOIN stats;
```

---

## 3. 성과 및 피드백

### 정량적 성과

| 지표 | 수치 |
|---|---|
| 데이터 압축률 | CSV 700MB → Parquet **129MB (82% 절감)** |
| 분석 대상 거래 | **185만 건** (2년치) |
| 프로모션 수혜 고객 | 월평균 **870명** 자동 추출 |
| 정산 자동화 건수 | **20,880건 / $4,283,219** |
| 이상 정산 탐지 | **349건** (Z-score > 3) |
| 이상치-부정거래 연관성 | 이상치 내 부정거래 비율 **7.7%** (전체 평균 0.5% 대비 15배) |
| Champions 캐시백 집중도 | 고객 25%가 전체 캐시백의 **49% 점유** |

### 정성적 성과

- SQL 단계에서 프로모션 조건(횟수·금액·부정거래)을 **뷰(View)로 모듈화**하여 조건 변경 시 단일 쿼리 수정만으로 대응 가능한 구조 설계
- RFM + K-Means 이중 세그먼트로 **정산 등급(GOLD/SILVER/BASIC)과 고객 가치(Champions~Lost)를 교차 분석**하여 프로모션 ROI 관점의 인사이트 도출
- BigQuery 과금 없이 DuckDB로 동일한 SQL 환경 구현 → **로컬 재현 가능한 포트폴리오** 구성

### 피드백 및 향후 고려사항

| 구분 | 내용 |
|---|---|
| **한계** | 시뮬레이션 데이터 기반으로 실제 PLCC 가맹점 거래 패턴과 차이 존재 |
| **한계** | 캐시백 조건·등급 기준은 가상 설계 (실제 현대카드 기준 아님) |
| **개선** | 실 운영 환경에서는 BigQuery + Looker Studio 연동 권장 |
| **개선** | Prophet 등 시계열 모델로 월별 캐시백 비용 예측 추가 가능 |
| **개선** | GOLD 등급 편중(98.5%) 해소를 위한 프로모션 조건 세분화 필요 |
| **개선** | 이탈 고객(Recency 481일, 72명) 재활성화 캠페인 설계로 확장 가능 |