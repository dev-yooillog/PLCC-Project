import os
import duckdb
import pandas as pd

BASE_DIR    = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TRAIN_CSV   = os.path.join(BASE_DIR, 'data', 'raw', 'fraudTrain.csv')
TEST_CSV    = os.path.join(BASE_DIR, 'data', 'raw', 'fraudTest.csv')
PARQUET_OUT = os.path.join(BASE_DIR, 'data', 'processed', 'transactions.parquet')
DUCKDB_OUT  = os.path.join(BASE_DIR, 'data', 'processed', 'plcc.duckdb')
SQL_DIR     = os.path.join(BASE_DIR, 'sql')

os.makedirs(os.path.join(BASE_DIR, 'data', 'processed'), exist_ok=True)

dtype_map = {
    'cc_num'   : 'int64',
    'amt'      : 'float32',
    'zip'      : 'int32',
    'city_pop' : 'int32',
    'unix_time': 'int64',
    'is_fraud' : 'int8',
    'lat'      : 'float32',
    'long'     : 'float32',
    'merch_lat': 'float32',
    'merch_long': 'float32',
}

train = pd.read_csv(TRAIN_CSV, dtype=dtype_map, parse_dates=['trans_date_trans_time'])
test  = pd.read_csv(TEST_CSV,  dtype=dtype_map, parse_dates=['trans_date_trans_time'])

df = pd.concat([train, test], ignore_index=True)
df.drop(columns=['Unnamed: 0'], inplace=True)

cat_cols = ['merchant', 'category', 'first', 'last', 'gender', 'street', 'city', 'state', 'job']
for c in cat_cols:
    df[c] = df[c].astype('category')

df['trans_num'] = df['trans_num'].astype('string')
df['dob']       = pd.to_datetime(df['dob'])

plcc_map = {
    'food_dining'   : '식음료',
    'grocery_pos'   : '식음료',
    'grocery_net'   : '식음료',
    'shopping_pos'  : '쇼핑',
    'shopping_net'  : '쇼핑',
    'personal_care' : '라이프스타일',
    'health_fitness': '라이프스타일',
    'kids_pets'     : '라이프스타일',
    'entertainment' : '엔터테인먼트',
    'travel'        : '엔터테인먼트',
    'home'          : '기타',
    'misc_pos'      : '기타',
    'misc_net'      : '기타',
    'gas_transport' : '기타',
}

df['plcc_category']    = df['category'].map(plcc_map).astype('category')
df['is_plcc_merchant'] = df['plcc_category'].isin(['식음료','쇼핑','라이프스타일','엔터테인먼트']).astype('int8')
print("  PLCC 카테고리 분포:")
print(df['plcc_category'].value_counts().to_string(index=True))

df['trans_year']  = df['trans_date_trans_time'].dt.year.astype('int16')
df['trans_month'] = df['trans_date_trans_time'].dt.month.astype('int8')
df['trans_ym']    = df['trans_date_trans_time'].dt.to_period('M').astype('string')
df['age']         = (df['trans_date_trans_time'].dt.year - df['dob'].dt.year).astype('int8')
print("  trans_year / trans_month / trans_ym / age 추가 완료")

df.to_parquet(PARQUET_OUT, engine='pyarrow', compression='snappy', index=False)
size_mb = os.path.getsize(PARQUET_OUT) / 1024 / 1024
print(f"  저장 완료: {PARQUET_OUT}")
print(f"  파일 크기: {size_mb:.1f} MB")

if os.path.exists(DUCKDB_OUT):
    os.remove(DUCKDB_OUT)

con = duckdb.connect(DUCKDB_OUT)

con.execute(f"""
    CREATE TABLE transactions AS
    SELECT * FROM read_parquet('{PARQUET_OUT.replace(os.sep, '/')}')
""")
print(f"  transactions 테이블 생성: {con.execute('SELECT COUNT(*) FROM transactions').fetchone()[0]:,}건")

sql_files = [
    '02_monthly_aggregation.sql',
    '03_promo_target.sql',
    '04_settlement.sql',
]

for fname in sql_files:
    fpath = os.path.join(SQL_DIR, fname)
    sql   = open(fpath, encoding='utf-8').read()
    con.execute(sql)
    print(f"  ✅ {fname} 실행 완료")

con.close()

print("\n" + "=" * 50)
print("전처리 완료!")
print(f"  Parquet : {PARQUET_OUT}")
print(f"  DuckDB  : {DUCKDB_OUT}")
print("=" * 50)