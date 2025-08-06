# 데이터베이스 테이블 관계 설명

## 📊 테이블 구조

### 1. `user_fcm_tokens` 테이블
사용자의 FCM 토큰을 저장하는 테이블

```sql
CREATE TABLE user_fcm_tokens (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  fcm_token TEXT NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(user_id)
);
```

### 2. `Todo` 테이블
사용자의 Todo/Notodo 항목을 저장하는 테이블

```sql
-- 주요 필드들
id UUID PRIMARY KEY,
author UUID REFERENCES user_fcm_tokens(user_id), -- 외래 키
category TEXT, -- 'todo' 또는 'notodo'
content TEXT,
created_at TIMESTAMP WITH TIME ZONE,
isDone BOOLEAN,
-- 기타 필드들...
```

## 🔗 테이블 간 관계

### 관계 설명
```
user_fcm_tokens (1) ←→ (N) Todo
```

- **1:N 관계**: 한 사용자는 여러 개의 Todo 항목을 가질 수 있음
- **외래 키**: `Todo.author` → `user_fcm_tokens.user_id`
- **CASCADE 삭제**: 사용자가 삭제되면 관련된 모든 Todo 항목도 삭제됨

### 관계의 의미
1. **사용자 식별**: `user_fcm_tokens.user_id`로 사용자를 고유하게 식별
2. **FCM 토큰 관리**: 각 사용자별로 FCM 토큰을 저장하고 관리
3. **Todo/Notodo 구분**: `Todo.category` 필드로 'todo'와 'notodo'를 구분
4. **자동 알림**: 사용자의 Todo/Notodo 상태에 따라 맞춤형 FCM 알림 전송

## 🎯 FCM 자동 알림 시스템에서의 활용

### 1. 사용자 상태 조회
```sql
-- 사용자별 오늘 Todo/Notodo 상태 조회
SELECT 
  uft.user_id,
  uft.fcm_token,
  COUNT(CASE WHEN t.category = 'todo' THEN 1 END) as todo_count,
  COUNT(CASE WHEN t.category = 'notodo' THEN 1 END) as notodo_count
FROM user_fcm_tokens uft
LEFT JOIN "Todo" t ON uft.user_id = t.author 
  AND t.created_at >= CURRENT_DATE
  AND t.created_at < CURRENT_DATE + INTERVAL '1 day'
GROUP BY uft.user_id, uft.fcm_token;
```

### 2. 메시지 조건 분기
- **둘 다 없음**: 아침/저녁 다른 메시지
- **Todo만 있음**: 응원 메시지
- **Notodo만 있음**: 격려 메시지

### 3. FCM 토큰 조회
```sql
-- 특정 사용자의 FCM 토큰 조회
SELECT fcm_token 
FROM user_fcm_tokens 
WHERE user_id = '사용자_ID';
```

## 🔧 마이그레이션 적용 방법

### 1. Supabase Dashboard에서 실행
```sql
-- 외래 키 제약 조건 추가
ALTER TABLE "Todo" 
ADD CONSTRAINT "fk_todo_author_user_fcm_tokens" 
FOREIGN KEY (author) REFERENCES user_fcm_tokens(user_id) 
ON DELETE CASCADE;
```

### 2. 인덱스 생성
```sql
CREATE INDEX idx_todo_author ON "Todo"(author);
CREATE INDEX idx_todo_author_category ON "Todo"(author, category);
CREATE INDEX idx_todo_created_at ON "Todo"(created_at);
```

### 3. 함수 생성
```sql
-- 사용자별 오늘 상태 조회 함수
CREATE OR REPLACE FUNCTION get_user_today_status(user_uuid UUID)
RETURNS TABLE(
  has_todo BOOLEAN,
  has_notodo BOOLEAN,
  last_todo_date TIMESTAMPTZ,
  last_notodo_date TIMESTAMPTZ
) AS $$
BEGIN
  RETURN QUERY
  SELECT 
    COUNT(CASE WHEN t.category = 'todo' THEN 1 END) > 0 as has_todo,
    COUNT(CASE WHEN t.category = 'notodo' THEN 1 END) > 0 as has_notodo,
    MAX(CASE WHEN t.category = 'todo' THEN t.created_at END) as last_todo_date,
    MAX(CASE WHEN t.category = 'notodo' THEN t.created_at END) as last_notodo_date
  FROM "Todo" t
  WHERE t.author = user_uuid
    AND t.created_at >= CURRENT_DATE
    AND t.created_at < CURRENT_DATE + INTERVAL '1 day';
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
```

## 📈 성능 최적화

### 1. 인덱스 전략
- `user_fcm_tokens(user_id)`: 사용자별 FCM 토큰 조회
- `Todo(author, category)`: 사용자별 Todo/Notodo 조회
- `Todo(created_at)`: 날짜별 조회

### 2. 뷰 활용
```sql
-- 사용자별 Todo 상태 뷰
CREATE OR REPLACE VIEW user_todo_status AS
SELECT 
  uft.user_id,
  uft.fcm_token,
  COUNT(CASE WHEN t.category = 'todo' THEN 1 END) as todo_count,
  COUNT(CASE WHEN t.category = 'notodo' THEN 1 END) as notodo_count
FROM user_fcm_tokens uft
LEFT JOIN "Todo" t ON uft.user_id = t.author 
  AND t.created_at >= CURRENT_DATE
  AND t.created_at < CURRENT_DATE + INTERVAL '1 day'
GROUP BY uft.user_id, uft.fcm_token;
```

## 🚨 주의사항

### 1. 데이터 무결성
- `user_fcm_tokens` 테이블에 사용자가 있어야 `Todo` 항목 생성 가능
- CASCADE 삭제로 인한 데이터 손실 주의

### 2. 성능 고려사항
- 대량의 Todo 항목이 있을 때 인덱스 활용
- 날짜 범위 쿼리 시 인덱스 효과적 활용

### 3. 보안
- RLS (Row Level Security) 정책으로 사용자별 데이터 접근 제한
- 관리자 권한으로만 전체 사용자 상태 조회 가능

## 🔄 자동화 워크플로우

1. **사용자 회원가입** → `user_fcm_tokens` 테이블에 FCM 토큰 저장
2. **Todo/Notodo 작성** → `Todo` 테이블에 항목 저장 (`author` 필드로 연결)
3. **자동 알림 스케줄** → Firebase Functions가 사용자 상태 조회
4. **맞춤형 메시지 생성** → Todo/Notodo 상태에 따라 메시지 분기
5. **FCM 전송** → `user_fcm_tokens`에서 FCM 토큰 조회하여 전송

이 구조를 통해 사용자별로 정확한 Todo/Notodo 상태를 파악하고, 맞춤형 FCM 알림을 자동으로 전송할 수 있습니다. 