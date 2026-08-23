# Guitar Attractor Print

30초의 일렉 기타 연주를 한 장의 추상 판화로 변환하는 Processing 프로젝트입니다. 제한된 색, 곡선형 경로, 반복되는 사각형과 선, 큰 여백을 사용해 일반적인 오디오 스펙트럼이나 입자 시각화가 아닌 완결된 평면 작품을 생성합니다.

## 준비

1. Processing 4를 설치합니다.
2. Processing의 **Sketch → Import Library → Manage Libraries**에서 `Sound`를 검색해 설치합니다.
3. 컴퓨터의 기본 입력 장치를 마이크 또는 오디오 인터페이스로 설정합니다.
4. `processing/GuitarAttractorPrint/GuitarAttractorPrint.pde`를 열고 실행합니다.

## 사용법

- `Space`: 새로운 30초 세션 시작
- `R`: 작품 초기화
- `S`: 현재 작품을 PNG로 저장
- `D`: 실제 오디오와 데모 신호 전환(녹화 중에는 전환되지 않음)
- `H`: 화면 안내 표시/숨기기

세션은 30초 후 자동으로 끝나며 `processing/GuitarAttractorPrint/exports`에 PNG를 저장합니다. 화면 안내는 저장 이미지에 포함되지 않습니다.

처음에는 `D`를 눌러 `DEMO SIGNAL` 모드에서 알고리즘을 확인하는 것이 좋습니다. 실제 입력에서는 사운드가 계속 유지되는 것만으로 도형이 늘어나지 않습니다. 새로운 피킹, 프레이즈 시작, 스펙트럼 변화가 감지될 때만 하나의 조형 묶음이 추가됩니다.

## 구성

- `GuitarAttractorPrint.pde`: 30초 세션과 화면 제어
- `AudioAnalyzer.pde`: 음량, 저·중·고역, 스펙트럼 변화 분석
- `Composition.pde`: 곡선 경로, 색면, 반복 블록 배치
- `Marks.pde`: 조형 파라미터와 Arduino 확장 지점
- `Palette.pde`: 제한 팔레트 로딩
- `Exporter.pde`: PNG 자동 저장
- `data/palettes.json`: 작품 팔레트

Arduino 코드는 아직 구현하지 않았습니다. 이후 실제 이펙터 파라미터를 시리얼로 받아 `EffectParameters.applyArduino()`에 전달하면 동일한 조형 엔진을 제어할 수 있습니다.
