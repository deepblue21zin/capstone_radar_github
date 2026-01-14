# 모듈화된 레이더 추적 시스템

IWR6843ISK mmWave 레이더를 이용한 실시간 객체 추적 시스템입니다.
3개의 독립 모듈로 구성되어 있어 팀 단위 개발이 가능합니다.

---

## 📦 파일 구조

```
project/
├── Module1_Preprocessing.m   # 데이터 수신 및 전처리
├── Module2_Clustering.m       # DBSCAN 클러스터링
├── Module3_Tracking.m         # 칼만 필터 트래킹
├── main.m                     # 통합 실행 파일
└── tracking_config_default.cfg # 센서 설정 파일
```

---

## 🚀 실행 방법

### 1. 하드웨어 준비
- IWR6843ISK 보드 연결
- COM 포트 확인 (장치 관리자)
  - 작은 번호: Config Port (예: COM13)
  - 큰 번호: Data Port (예: COM14)

### 2. 코드 설정
`main.m` 파일에서 포트 번호 수정:
```matlab
configPort = 'COM13';  % 본인의 Config Port
dataPort   = 'COM14';  # 본인의 Data Port
```

### 3. 실행
```matlab
>> main
```

---

## 🔧 모듈별 설명

### Module 1: Preprocessing (전처리)
**책임자: Person 1**

**기능:**
- IWR6843ISK 센서 초기화
- 실시간 데이터 수신
- 속도 필터링 (0.2 m/s 이상)
- 거리 필터링 (12m 이내)
- Boundary Box 필터링

**출력:**
- `filteredDetections`: 필터링된 detection 배열
- `rawCount`: 원본 detection 개수
- `filteredCount`: 필터링 후 개수

**독립 테스트 방법:**
```matlab
% 더미 데이터로 테스트
module1 = Module1_Preprocessing(cfgFile, configPort, dataPort);
[filtered, raw, filt, rawPos, dynPos] = module1.process();
fprintf('Raw: %d → Filtered: %d\n', raw, filt);
```

---

### Module 2: Clustering (클러스터링)
**책임자: Person 2**

**기능:**
- DBSCAN 알고리즘 적용
- 인접한 detection 병합
- 평균 위치/속도 계산
- MeasurementNoise 크기 조정

**출력:**
- `clusteredDetections`: 클러스터링된 detection 배열
- `preCount`: 클러스터링 전 개수
- `postCount`: 클러스터링 후 개수
- `mergedCount`: 병합된 개수

**독립 테스트 방법:**
```matlab
% 더미 detection 생성
module2 = Module2_Clustering();
dummyDets = {objectDetection(0, [1;2;1;0;0;0], 'MeasurementNoise', eye(6))};
[clustered, pre, post, merged] = module2.process(dummyDets, 0);
fprintf('Clustering: %d → %d (Merged: %d)\n', pre, post, merged);
```

**파라미터 조정:**
```matlab
module2.setParameters(epsilon, minPts);
% epsilon: 클러스터링 거리 (기본 1.0m)
% minPts: 최소 포인트 수 (기본 1)
```

---

### Module 3: Tracking (트래킹)
**책임자: Person 3**

**기능:**
- JPDA 트래커 관리
- 칼만 필터 상태 추정
- Track ID 할당 및 관리
- Track 생성/삭제 로직

**출력:**
- `tracks`: objectTrack 배열
- `numTracks`: 활성 트랙 개수

**독립 테스트 방법:**
```matlab
% 더미 detection으로 테스트
module3 = Module3_Tracking();
dummyDets = {objectDetection(0, [1;2;1;0;0;0], 'MeasurementNoise', eye(6))};
[tracks, numTracks] = module3.process(dummyDets, 0);
fprintf('Active Tracks: %d\n', numTracks);
```

**파라미터 조정:**
```matlab
module3.setParameters(assignThresh, confirmThresh, deleteThresh);
% assignThresh: [50 100] (연관 임계값)
% confirmThresh: [3 4] (트랙 확정 임계값)
% deleteThresh: [5 5] (트랙 삭제 임계값)
```

---

## 🧪 개발 워크플로우

### Phase 1: 독립 개발 (주차 1-3)
각자 더미 데이터로 모듈 개발:

```matlab
% Person 1: Module1_Preprocessing.m 개발
% - 더미 센서 데이터 생성 함수 작성
% - 필터링 로직 테스트

% Person 2: Module2_Clustering.m 개발
% - 밀집된 포인트 생성
% - DBSCAN 결과 확인

% Person 3: Module3_Tracking.m 개발
% - 직선 운동하는 객체 시뮬레이션
% - Track ID 유지 확인
```

### Phase 2: 통합 테스트 (주차 4-5)
1. **1+2 통합**: 전처리 → 클러스터링
2. **1+2+3 통합**: 전처리 → 클러스터링 → 트래킹
3. **main.m 실행**: 전체 시스템 테스트

### Phase 3: 최적화 (주차 6-8)
- 실제 환경에서 파라미터 튜닝
- FPS 최적화
- 오류 처리 강화

---

## 📊 데이터 흐름

```
IWR6843ISK Sensor
    ↓
[Module 1] Preprocessing
    ↓ filteredDetections (10-50개)
[Module 2] Clustering
    ↓ clusteredDetections (5-20개)
[Module 3] Tracking
    ↓ tracks (1-10개)
Visualization
```

---

## ⚙️ 파라미터 튜닝 가이드

### 전처리 (Module 1)
```matlab
module1.minSpeedThreshold = 0.3;  % 느린 객체 무시
module1.maxRange = 15;            % 탐지 범위 확장
```

### 클러스터링 (Module 2)
```matlab
% 병합을 더 많이 하려면
module2.dbscanEpsilon = 1.5;  % 거리 증가

% 병합을 덜 하려면
module2.dbscanEpsilon = 0.5;  % 거리 감소
```

### 트래킹 (Module 3)
```matlab
% False positive 많으면
module3.setParameters([30 50], [4 5], [5 5]);  % 더 엄격

% Track 끊김 많으면
module3.setParameters([100 200], [2 3], [8 10]);  # 더 관대
```

---

## ❗ 문제 해결

### 센서 초기화 실패
```
원인: COM 포트 오류
해결: 장치 관리자에서 포트 번호 확인
```

### FPS 낮음 (< 10 FPS)
```
원인: 시각화 오버헤드
해결: drawnow 호출 주기 증가 (mod 값 조정)
```

### Track ID 자주 바뀜
```
원인: Track 삭제 임계값이 낮음
해결: DeletionThreshold 증가 [8 10]
```

### 여러 객체가 하나로 병합됨
```
원인: DBSCAN epsilon이 큼
해결: dbscanEpsilon 감소 (0.5~0.8)
```

---

## 📝 개발 체크리스트

### Person 1 (전처리)
- [ ] 센서 초기화 성공
- [ ] 데이터 수신 안정화
- [ ] 필터링 동작 확인
- [ ] Boundary Box 테스트

### Person 2 (클러스터링)
- [ ] DBSCAN 구현 완료
- [ ] 병합 로직 검증
- [ ] MeasurementNoise 처리
- [ ] 더미 데이터 테스트

### Person 3 (트래킹)
- [ ] JPDA 트래커 초기화
- [ ] Track ID 유지 확인
- [ ] 칼만 필터 동작 검증
- [ ] 파라미터 최적화

---

## 📞 문의

각 모듈 담당자에게 문의하거나, 통합 문제는 팀 회의에서 논의
