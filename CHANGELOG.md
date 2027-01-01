# Changelog

## [1.0.5-beta.11](https://github.com/Jo-vani/Retrine/compare/v1.0.5-beta.10...v1.0.5-beta.11) (2027-01-01)


### Fixes

* %orig 뒤 조건 누락으로 터치 영역 확장이 빠지는 문제 수정 ([#337](https://github.com/Jo-vani/Retrine/issues/337)) ([3aea70b](https://github.com/Jo-vani/Retrine/commit/3aea70b8541ba56093f9776ab74e023bb825a883))
* 3분할 ±10초 탐색 제스처 미작동 및 플레이어 제목 행 사라짐 수정 ([#415](https://github.com/Jo-vani/Retrine/issues/415)) ([a8caee2](https://github.com/Jo-vani/Retrine/commit/a8caee27f32dfe1530a1c9bdf549387a0085e1cf))
* About·Updater·WireGuard·AdBlock 결함 및 성능 개선 ([a50f534](https://github.com/Jo-vani/Retrine/commit/a50f5347713a62c26822350b094e76daf2af3f6c))
* AI 음악 건너뛰기 옵션 추가 ([#488](https://github.com/Jo-vani/Retrine/issues/488)) ([ac4b4b6](https://github.com/Jo-vani/Retrine/commit/ac4b4b62c936e7af3c8d7e205253eab1f14584a3)), closes [#169](https://github.com/Jo-vani/Retrine/issues/169)
* Album·Playlist·Artist 감사 버그 및 스크롤 성능 개선 ([62db830](https://github.com/Jo-vani/Retrine/commit/62db830a033a61c355849e4fc5ca0aa57c59bfab))
* AMLL 가사 소스·가려진 단어 복원 추가 및 후리가나 보완 ([851664d](https://github.com/Jo-vani/Retrine/commit/851664dd618145677d23361c27e35886464bc56a))
* Apple Music 스타일 빠른 프리셋 추가 ([#431](https://github.com/Jo-vani/Retrine/issues/431)) ([0c47d59](https://github.com/Jo-vani/Retrine/commit/0c47d5908355895ed3f0db6073120b29eb6dbe9e))
* Apple 스타일 대기열 스와이프 오선택 방지 및 편집 상태 동기화 ([#427](https://github.com/Jo-vani/Retrine/issues/427)) ([37faae1](https://github.com/Jo-vani/Retrine/commit/37faae129511c3343d0eea04045b8dcb536a07ff)), closes [#411](https://github.com/Jo-vani/Retrine/issues/411)
* Apple 스타일 대기열 행 스와이프 추가·제거 제스처 추가 ([#411](https://github.com/Jo-vani/Retrine/issues/411)) ([7186c4d](https://github.com/Jo-vani/Retrine/commit/7186c4d72ed8755084ac30a985ee66b80c0f9f97))
* Apple 탭 바 간격 불균일 및 선택 강조색 미적용 수정 ([#436](https://github.com/Jo-vani/Retrine/issues/436)) ([f5dbba4](https://github.com/Jo-vani/Retrine/commit/f5dbba45041106e2ca6363164d2d2ee8ddc9eeb6))
* Apple 탭 바 축소 플래터 어두워짐 및 설정 검색 바 간격 보정 ([#436](https://github.com/Jo-vani/Retrine/issues/436)) ([387aa81](https://github.com/Jo-vani/Retrine/commit/387aa81c5ee76eed1d0bd8a19853b7f0ba8b9c16))
* AutoMix 미조정 저장 방지 및 프리빌트 키트 커스텀 아이콘 해시 반영 ([#527](https://github.com/Jo-vani/Retrine/issues/527)) ([49bfa20](https://github.com/Jo-vani/Retrine/commit/49bfa209241913679f0e7b516bd8537994d16a5f))
* CD 위 움직이는 커버 설명을 명확히 하고 상태 로그 추가 ([65315e7](https://github.com/Jo-vani/Retrine/commit/65315e7bd23b6922720078d89e6220e27fac4b77))
* check-platform 백업 키 분류 및 오류 로그 위반 수정 ([ccb3abd](https://github.com/Jo-vani/Retrine/commit/ccb3abd65d6fcd1b0caca98255db6aa29fc79dbd))
* Clover 가사 비주얼라이저·잠금화면 카드·탭바 셰이더 및 씬 비디오 추가 ([45f1042](https://github.com/Jo-vani/Retrine/commit/45f104283f42b3d76432ddde67730980e850cacb))
* DJ 곡 부족 시 메인 스레드 무한 반복 방지 ([bbc22f8](https://github.com/Jo-vani/Retrine/commit/bbc22f87da36a9bb38163cb94baab55c4e438a6c))
* DJ 시트 복귀 후 미니 플레이어 배경이 사라지던 문제 수정 ([#481](https://github.com/Jo-vani/Retrine/issues/481)) ([8f42b63](https://github.com/Jo-vani/Retrine/commit/8f42b634b5aa34b2f266418c0f2a4eefcb666f19))
* DJ 음성 렌더 처리를 업스트림 동작으로 되돌림 ([adf366f](https://github.com/Jo-vani/Retrine/commit/adf366faf197a1e8f0d92db0bc7caa34548ad762))
* DJ 음성 선택기 닫기 버튼 시인성과 탭 막대 셰이더 중복·번역 수정 ([8ae5275](https://github.com/Jo-vani/Retrine/commit/8ae52757e48d2d3ca4a508e7ab2bef3d3f067d5c))
* DJ 큐 고갈 복구, 일시정지 재생 복구, 앞쪽 트림 재인코딩 및 백업 키 보강 ([#522](https://github.com/Jo-vani/Retrine/issues/522)) ([0be51e6](https://github.com/Jo-vani/Retrine/commit/0be51e6af84f6bed401c2aa6ebd1617cb6f53e3b))
* home-tiles 하네스의 SGRStyleTabBar 스텁 갱신 ([#492](https://github.com/Jo-vani/Retrine/issues/492)) ([d1e71a5](https://github.com/Jo-vani/Retrine/commit/d1e71a5edd34300b85ada03e31e03171e55cb353))
* iOS 16 기본 대기열을 터치하면 종료되던 문제 수정 ([#514](https://github.com/Jo-vani/Retrine/issues/514)) ([8b93d88](https://github.com/Jo-vani/Retrine/commit/8b93d884844aad66d96f0577ffebff0828ea8303))
* iOS 26 미만 뒤로 버튼 밀림과 낮은 검색창 수정 ([#512](https://github.com/Jo-vani/Retrine/issues/512)) ([a2c84c7](https://github.com/Jo-vani/Retrine/commit/a2c84c7ce00e75ead31f70afd7b8980fcf94e713))
* iOS 26 미만 뒤로 버튼과 스크롤 제목 어긋남 수정 ([#503](https://github.com/Jo-vani/Retrine/issues/503)) ([a7db60a](https://github.com/Jo-vani/Retrine/commit/a7db60af88da7703ce8d5b36680098044d2df9fe)), closes [#512](https://github.com/Jo-vani/Retrine/issues/512)
* iOS 26 화면 전환 중 상세 내비게이션 바 외관 변경 지연 ([#376](https://github.com/Jo-vani/Retrine/issues/376)) ([30572bd](https://github.com/Jo-vani/Retrine/commit/30572bd1be765587ee2a30fbe4544b82077150fd))
* iPad 분할 드래그 간섭과 일반 플리 초기 스크롤 수정 ([#417](https://github.com/Jo-vani/Retrine/issues/417)) ([d583902](https://github.com/Jo-vani/Retrine/commit/d583902d1d3584fa2500afd8a037738c710c78f0))
* iPad 분할 드래그 시 트랙 밀림 및 가로 상단 칩 잘림 수정 ([#417](https://github.com/Jo-vani/Retrine/issues/417)) ([91ffa30](https://github.com/Jo-vani/Retrine/commit/91ffa3036f0e4c25c04c89caf653bbf7b21a2480))
* iPad 좋아요 아트워크 잔존·가로 정렬·진입 스크롤 수정 ([#417](https://github.com/Jo-vani/Retrine/issues/417)) ([2d6207a](https://github.com/Jo-vani/Retrine/commit/2d6207ad988b1e9508c3f0d3a7d64574c7ee087d))
* iPad 커버 옆 배치 해제 직후 플레이리스트 설명 잘림 수정 ([#332](https://github.com/Jo-vani/Retrine/issues/332)) ([5608c99](https://github.com/Jo-vani/Retrine/commit/5608c99b3360b15e7fe72e9c0bb63f1a371f37e0))
* iPad 커버 옆 플레이리스트 설명이 일찍 잘리던 문제 수정 ([961f8db](https://github.com/Jo-vani/Retrine/commit/961f8db61693bd71f7eed71862db55b3317af453))
* iPad 플레이어 열기 멈춤과 재설계 페이지·가사 폭 수정 ([4f2597a](https://github.com/Jo-vani/Retrine/commit/4f2597a646a943ea3835f355bb58b3a7b9a7a219))
* iPad 화면 모양 설정 스트립 레이아웃 정렬 수정 ([#482](https://github.com/Jo-vani/Retrine/issues/482)) ([e209eff](https://github.com/Jo-vani/Retrine/commit/e209eff3e87639fea38c36646047d2c8c7864504))
* Mod 설정 링크 섹션에 Discord·Telegram 항목 추가 ([e607b94](https://github.com/Jo-vani/Retrine/commit/e607b94c4891998efd568b7cb5b2b721148dcae4))
* Native UI 및 Live Activity 감사 결함·성능 수정 ([cbc29a7](https://github.com/Jo-vani/Retrine/commit/cbc29a7685d0ff5d1dca42d94aa94f35e92d9910))
* **native-player:** hide OnTour "Live events near you" scroll card ([#475](https://github.com/Jo-vani/Retrine/issues/475)) ([d87b57b](https://github.com/Jo-vani/Retrine/commit/d87b57becfab95eb954ef664e693c98fcfeed393))
* party-relay IPv6·미입장 타임아웃과 Filebin 업로드 보안 강화 ([25ce1df](https://github.com/Jo-vani/Retrine/commit/25ce1df1b98bd39e0260825f22acc844916c7da8))
* PBKDF2 PRF NULL 생략 PKCS[#12](https://github.com/Jo-vani/Retrine/issues/12) 인증서 가져오기 호환성 추가 ([2a68622](https://github.com/Jo-vani/Retrine/commit/2a686224179f30ddd4e62373904ee3a5f3bf30b4))
* phone.py iproxy 실행 시 작업 디렉터리를 루트로 고정 ([6000508](https://github.com/Jo-vani/Retrine/commit/6000508c036d17f92eb49e779a4341a884e0608d))
* phone.py 앱 기동 직후 드라이버 연결 끊김 재시도 추가 ([7582c42](https://github.com/Jo-vani/Retrine/commit/7582c42b5cea70c57976377248e68f8970922bdc))
* PiP 가사 세로 중앙 배치 및 위치 설정 추가 ([#374](https://github.com/Jo-vani/Retrine/issues/374)) ([389801a](https://github.com/Jo-vani/Retrine/commit/389801ae372d7bc8b871a93f9482c6750330dbc7))
* Pixie 다운로드 목록 새로고침 시 대기 상태 트랙 누락 수정 ([#370](https://github.com/Jo-vani/Retrine/issues/370)) ([5705bf9](https://github.com/Jo-vani/Retrine/commit/5705bf92bb6529fb1a7344b9b88561db7bb6469c))
* Redesigned Kit 성능·누수·레이아웃 버그 수정 및 씬 상태 통합 ([13c06ba](https://github.com/Jo-vani/Retrine/commit/13c06ba064035547e711f3eba0071020bd944a5e))
* Redesigned 테마·컨텍스트 메뉴·페이지 결함 및 성능·누수 수정 ([ccdb15b](https://github.com/Jo-vani/Retrine/commit/ccdb15b5186a4565659196be5ac95b1bb37ad2d2))
* Retrine DJ X 직후 실행 취소 지원 ([#364](https://github.com/Jo-vani/Retrine/issues/364)) ([ce8ffa8](https://github.com/Jo-vani/Retrine/commit/ce8ffa88ecdd6e537252838fe8dc5f5157b04177))
* Retrine DJ 재생 때 DJ 화면이 뜨지 않던 문제 수정 ([f507f98](https://github.com/Jo-vani/Retrine/commit/f507f98b89fe346f8aba1c76612d53098211baca))
* Retrine DJ 취향 학습과 선곡·요청·재생 흐름 개선 ([9eab12f](https://github.com/Jo-vani/Retrine/commit/9eab12f1a907ec37e4da5bd0e12c5c887bec3833))
* Retrine DJ 하이브리드 확장 및 앱 아이콘 스튜디오·팩 추가 ([f4f89c0](https://github.com/Jo-vani/Retrine/commit/f4f89c05f4c8944d41e7848357f3c15fc381fb04))
* Saved in 시트 iOS 26+ 리퀴드 글래스·상단 원형 버튼 적용 ([#365](https://github.com/Jo-vani/Retrine/issues/365)) ([6fe3019](https://github.com/Jo-vani/Retrine/commit/6fe30191079f8f00d8d5451f074c9bd860186310))
* Saved in 플레이리스트 저장 시트 Apple Music 스타일 개선 ([#365](https://github.com/Jo-vani/Retrine/issues/365)) ([dfc0442](https://github.com/Jo-vani/Retrine/commit/dfc0442239c065e9b7f28704b635a9873d650e92))
* SGRPlayerOpenConnect Swift 제스처 대상 크래시 수정 ([#491](https://github.com/Jo-vani/Retrine/issues/491)) ([2d543f7](https://github.com/Jo-vani/Retrine/commit/2d543f731e0d447865fd7d05bd2b98186a8a0cf2))
* Show all 필터 칩 선택 동기화 및 전체 카탈로그 병렬 로딩 개선 ([#288](https://github.com/Jo-vani/Retrine/issues/288)) ([ce3251a](https://github.com/Jo-vani/Retrine/commit/ce3251a55d7bdd41ffc06b1ecb2c2efa3d3b90a2))
* Sing 곡별 스템 캐시·자동 접기 필·플레이어 믹서 및 Stage 패널 추가 ([461f9fa](https://github.com/Jo-vani/Retrine/commit/461f9fa1fc57f348a0df62033a35759855f3ac3a))
* Spoof Premium에서 Premium 탭 페이지 등록 유지 ([#514](https://github.com/Jo-vani/Retrine/issues/514)) ([38002d0](https://github.com/Jo-vani/Retrine/commit/38002d0b45c7165840eeb697fb8233b0e957bb33))
* Spoof Premium에서 남은 업셀 3종과 광고 스캔 끄기 ([c148c1a](https://github.com/Jo-vani/Retrine/commit/c148c1a78a6c25b1b8aba1a913833553aa66943c))
* Spotify 9.2.10 아티스트 좋아요 피처링 곡 누락 복구 ([#416](https://github.com/Jo-vani/Retrine/issues/416)) ([65088fb](https://github.com/Jo-vani/Retrine/commit/65088fb2e58154b54612564388c65a2eeaf89b56))
* Spotify 9.2.10 호스트 계약·무음 폴백 5건 수정 ([9437b3a](https://github.com/Jo-vani/Retrine/commit/9437b3a880b83a4bfef71f8027c3d05c35672bb4))
* Spotify 9.2.10 호환성·홈·좋아요·통계·구형 iOS 보완 ([4d231fa](https://github.com/Jo-vani/Retrine/commit/4d231fa41ecffa1b5694f2462acf6b0bff1c9bc4))
* Spotify의 AI 페르소나 판정으로 AI 음악 건너뛰기 ([#488](https://github.com/Jo-vani/Retrine/issues/488)) ([2278d43](https://github.com/Jo-vani/Retrine/commit/2278d43238663757e637c2b2524a23b26f245d44)), closes [#169](https://github.com/Jo-vani/Retrine/issues/169)
* Stats·DJ·SponsorBlock·Party·LocalFiles·음악 인식 개선 ([c115929](https://github.com/Jo-vani/Retrine/commit/c11592957872aa258253dcc212f3f15b4efb40e6))
* What's New 시트와 업데이트 페이지에 커뮤니티 링크 추가 ([1785331](https://github.com/Jo-vani/Retrine/commit/178533192ee2d944e4816cfc04181f5bae86b38d))
* 가로 모드 큰 가사 영역 확대 및 녹색 버튼·음량 막대 수정 ([#490](https://github.com/Jo-vani/Retrine/issues/490)) ([5521c9b](https://github.com/Jo-vani/Retrine/commit/5521c9b132f2743a9a6d89cd94e27bf6e68b2266))
* 가로 모드 큰 가사 표시 밀도와 크기 개선 ([#490](https://github.com/Jo-vani/Retrine/issues/490)) ([74c6bc8](https://github.com/Jo-vani/Retrine/commit/74c6bc884e06aea995d1ec0b3894315f150dee73)), closes [#169](https://github.com/Jo-vani/Retrine/issues/169)
* 가로 모드 큰 가사 활성화 시 재생·이전·다음 곡 컨트롤 표시 ([#490](https://github.com/Jo-vani/Retrine/issues/490)) ([2943c8c](https://github.com/Jo-vani/Retrine/commit/2943c8c086c04b508d353d1b928f49947c620bf7))
* 가로 모드 플레이어 닫기 버튼에 숨김 설정 적용 ([#413](https://github.com/Jo-vani/Retrine/issues/413)) ([9afbc82](https://github.com/Jo-vani/Retrine/commit/9afbc82cf5418a41f8cf9ced516f756d812191e2))
* 가로 플레이어 닫기·가사 도구 버튼 정렬 개선 ([f789cd1](https://github.com/Jo-vani/Retrine/commit/f789cd1052a0a391d161243bac50c843a7266b66))
* 가로 플레이어 대기열·저장 시트에서 가로 모드 유지 ([#490](https://github.com/Jo-vani/Retrine/issues/490)) ([3a85c7b](https://github.com/Jo-vani/Retrine/commit/3a85c7b1ec6e8caefd608c356552b179c91fd6e9))
* 가로 플레이어 뒤 세로 AutoMix 커버 블렌딩 중단 ([#477](https://github.com/Jo-vani/Retrine/issues/477)) ([ac5d7f0](https://github.com/Jo-vani/Retrine/commit/ac5d7f0f913e162d39f8e48a1e85da943e2632cf))
* 가로 플레이어 셰이더의 터치 영역과 저장 상태 수정 ([84f82a0](https://github.com/Jo-vani/Retrine/commit/84f82a002e9b9990e5c60352b10829767bdaea8a))
* 가로 플레이어 앨범 커버 여백·둥근 모서리 옵션 추가 ([#392](https://github.com/Jo-vani/Retrine/issues/392)) ([0046d07](https://github.com/Jo-vani/Retrine/commit/0046d0711c98fc529d68d0f7ee9105532620d48b))
* 가로 플레이어 전체 채움 닫기 버튼 가림 수정 ([25b7b1e](https://github.com/Jo-vani/Retrine/commit/25b7b1e15916e15fb6190a811efe3677d0e3a887))
* 가로 플레이어·앱 룩·플레이어 스타일·앱 회전 추가 ([dcfa81f](https://github.com/Jo-vani/Retrine/commit/dcfa81f461f9c70093d30f939dbcaf17761b5d3f))
* 가로 플레이어의 가사 PiP와 재시작 표시 보완 ([4bbaec5](https://github.com/Jo-vani/Retrine/commit/4bbaec53050b27bc285809d0a9fb87024e30bef6))
* 가로 화면 아트워크 없음 시 세로 영상 준비 중단 ([#477](https://github.com/Jo-vani/Retrine/issues/477)) ([946134e](https://github.com/Jo-vani/Retrine/commit/946134ed1cbf6b94ab4d658ca799833597d663d2))
* 가사 PiP 레이아웃·카라오케·중단 큐잉·핀치 제스처 개선 ([28a55cd](https://github.com/Jo-vani/Retrine/commit/28a55cd829c3dcfff3161661c16b92285a73059e))
* 가사 기본 크기를 30pt로 복원하고 크기 설정을 pt 단위로 통일 ([3f5b78a](https://github.com/Jo-vani/Retrine/commit/3f5b78a9232c19736f79b95de19ea5cbed2ab230))
* 가사 매칭·Retrine DJ 고도화 및 번체 중국어 추가 ([d5bf8d4](https://github.com/Jo-vani/Retrine/commit/d5bf8d42366e605fd55c07bda47f9341e19b0196))
* 가사 모드 커버 탭 닫기 및 발열 시 정지 커버 전환 수정 ([#500](https://github.com/Jo-vani/Retrine/issues/500)) ([731b525](https://github.com/Jo-vani/Retrine/commit/731b5252ff65bbf14b2bbe8911eaa1c495bd290f))
* 가사 화면 독립 배경 설정 추가 ([#405](https://github.com/Jo-vani/Retrine/issues/405)) ([a87f675](https://github.com/Jo-vani/Retrine/commit/a87f6756fb898fe64308be1e97db166ef2f183fa))
* 가사·번역 저장과 잠금 화면의 곡 전환 개선 ([053d606](https://github.com/Jo-vani/Retrine/commit/053d6062aaa039c30e592ea0ab97a669a77799c9))
* 가사·번역·파싱 결함 수정 및 성능 최적화 ([afe2338](https://github.com/Jo-vani/Retrine/commit/afe2338fed45e584875524f2e1edaa2da4b95b59))
* 가져온 LRC 삭제 시 가사 로딩 표시기 복구 ([#437](https://github.com/Jo-vani/Retrine/issues/437)) ([c4117bf](https://github.com/Jo-vani/Retrine/commit/c4117bf67d824880fdb73981a7ff17843a47ec1c))
* 같은 앨범 연속 재생 시 잠금 화면 아트워크 식별자 충돌 수정 ([#336](https://github.com/Jo-vani/Retrine/issues/336)) ([f00d408](https://github.com/Jo-vani/Retrine/commit/f00d4088fa1c26cf801975cd6e7a929207b2df06))
* 검색 가사 일치 행에서 재생 수가 제목에 붙는 문제 수정 ([#385](https://github.com/Jo-vani/Retrine/issues/385)) ([2c2f224](https://github.com/Jo-vani/Retrine/commit/2c2f224464d4f8e83e410ecf35ced62c1bec62ad))
* 검색 결과 비-트랙 저장 버튼 지연 마운트와 열 정렬 수정 ([#531](https://github.com/Jo-vani/Retrine/issues/531)) ([2cad931](https://github.com/Jo-vani/Retrine/commit/2cad9310297a2a899d593f2ada7edab9e82e3cfb))
* 검색 다중 선택 및 네이티브 전체 디스코그래피 커스텀 지원 ([#327](https://github.com/Jo-vani/Retrine/issues/327), [#288](https://github.com/Jo-vani/Retrine/issues/288)) ([a12752a](https://github.com/Jo-vani/Retrine/commit/a12752ac9ef73be70b0e238eac30b8100acd016c))
* 검색 상단 카드 재생 수 표시 시 제목 겹침 수정 ([#385](https://github.com/Jo-vani/Retrine/issues/385)) ([24480d3](https://github.com/Jo-vani/Retrine/commit/24480d347836ee18e3f568b1d81c97660f9fc680))
* 검색 탭 키보드 자동 열기 중복 설정 통합 및 이중 포커스 방지 ([#458](https://github.com/Jo-vani/Retrine/issues/458)) ([17e5205](https://github.com/Jo-vani/Retrine/commit/17e52051685a69533f18e48774ad8423dc8ac2e3))
* 검색 하위 페이지 복귀 직후 뒤로 갈 때 키보드 재활성화 방지 ([#458](https://github.com/Jo-vani/Retrine/issues/458)) ([e639ab3](https://github.com/Jo-vani/Retrine/commit/e639ab3de95075cf9549a45f29ec3c382a5a8410))
* 검색·라디오·커넥트·웹리모트·글꼴 결함 수정 및 최적화 ([6d2be1f](https://github.com/Jo-vani/Retrine/commit/6d2be1f8876dc1356127e6def9df45e48d079eae))
* 검색·플레이리스트 트랙 메뉴 초기 크기 지연 확장 수정 ([#378](https://github.com/Jo-vani/Retrine/issues/378)) ([8f13e7d](https://github.com/Jo-vani/Retrine/commit/8f13e7dd5e57b3a62d19089cac1c0c801c6e2194))
* 결합 캐러셀 SupplementaryItemView 셀 상속 인식 보완 ([#490](https://github.com/Jo-vani/Retrine/issues/490)) ([d0bd652](https://github.com/Jo-vani/Retrine/commit/d0bd652ab7855c850e94835cdcc9ef002636facf)), closes [#169](https://github.com/Jo-vani/Retrine/issues/169)
* 겹쳐 뜬 화면 뒤에서 로고 효과가 다시 도는 문제 수정 ([8a25671](https://github.com/Jo-vani/Retrine/commit/8a256713b613d5d11ebca73baf0c6342b2780ef3))
* 곡 제목 탐색 바와 맞춤 장르·무드 필터 추가 ([#465](https://github.com/Jo-vani/Retrine/issues/465)) ([6b245e2](https://github.com/Jo-vani/Retrine/commit/6b245e254407679936e0b8e5b5dca220c42ef7d4))
* 곡 크레딧에서 아티스트 탭 시 플레이어·시트 미닫힘 수정 ([#382](https://github.com/Jo-vani/Retrine/issues/382)) ([41ee7f7](https://github.com/Jo-vani/Retrine/commit/41ee7f7036421ad1565d26bea11dbab4687d5697))
* 곡별·장르별 오디오 DSP 프리셋 자동 전환 추가 ([#169](https://github.com/Jo-vani/Retrine/issues/169)) ([51eb0e2](https://github.com/Jo-vani/Retrine/commit/51eb0e22e867f6249bc95e4b71050f8c4c037802))
* 공간 악기 믹서 단독 솔로·뮤트·레벨 연동 및 무대 배치 프리셋 추가 ([#169](https://github.com/Jo-vani/Retrine/issues/169)) ([cc3fc17](https://github.com/Jo-vani/Retrine/commit/cc3fc1707996e1c47a4cef36589485f96f375bc8))
* 기기 내 AutoMix 곡 맞춤 전환과 최적의 믹스 순서 추가 ([#509](https://github.com/Jo-vani/Retrine/issues/509)) ([0b03c2d](https://github.com/Jo-vani/Retrine/commit/0b03c2d787b66bf82d333bd53fbb130d21d892fb))
* 기기 내 AutoMix가 곡이 넘어갈 때 섞이지 않던 문제 수정 ([#509](https://github.com/Jo-vani/Retrine/issues/509)) ([56d8716](https://github.com/Jo-vani/Retrine/commit/56d8716c4c2a5cf8162c0229a1ce0f57e43da6e1))
* 기기에서 만드는 Retrine DJ 업스트림 이식 ([862d016](https://github.com/Jo-vani/Retrine/commit/862d016de6bcd5f8c458cbf28fa2fd693bcb8d34))
* 기본 화면 플레이어·재설계 대기열 앨범 커버 자르기 반영 ([#496](https://github.com/Jo-vani/Retrine/issues/496)) ([a66a87c](https://github.com/Jo-vani/Retrine/commit/a66a87c0a30156bb4b0b13e641d2b093b8a47295)), closes [#463](https://github.com/Jo-vani/Retrine/issues/463)
* 긴 제목·아티스트 마키 스크롤 방식 선택 옵션 추가 ([#403](https://github.com/Jo-vani/Retrine/issues/403)) ([9a5e1d3](https://github.com/Jo-vani/Retrine/commit/9a5e1d3229a62d59270d018c0ca17877f6f08ddf))
* 긴 트랙 제목 재사용 시 앨범 행 높이 누적 방지 ([#379](https://github.com/Jo-vani/Retrine/issues/379)) ([5f2ea1b](https://github.com/Jo-vani/Retrine/commit/5f2ea1b6ebd348da521be8993a73051dffa1c7e0))
* 꾸민 움직이는 앨범 표지의 레이어 누적 제거 ([2cffe3c](https://github.com/Jo-vani/Retrine/commit/2cffe3c3f7475475f2d03e49813ad6efa41e297e))
* 내장 스피커 기기 아이콘 표시 옵션 추가 ([#320](https://github.com/Jo-vani/Retrine/issues/320)) ([f299d0d](https://github.com/Jo-vani/Retrine/commit/f299d0daaf3eab516fa6b86e01ca3a365e53566d))
* 노래방 악기 볼륨·듀엣·Combined 모델과 무대 이식 ([1d82a31](https://github.com/Jo-vani/Retrine/commit/1d82a31a66d3b8d4596448c1463e9f54992c0b5c))
* 늦게 온 앨범 추천 줄의 높이를 저작권 줄에 정확히 반영 ([#446](https://github.com/Jo-vani/Retrine/issues/446)) ([b630933](https://github.com/Jo-vani/Retrine/commit/b630933430fbcc218f977fa3103f2772373a30de))
* 단일 트랙 내보내기 실패 시 원인 오류 메시지 전달 ([#338](https://github.com/Jo-vani/Retrine/issues/338)) ([0d52246](https://github.com/Jo-vani/Retrine/commit/0d522466af1352fa522cb0707ed74a0b10df50bd))
* 대기열 닫는 중 첫 탭이 무시되던 문제 수정 ([#351](https://github.com/Jo-vani/Retrine/issues/351)) ([e3c1a11](https://github.com/Jo-vani/Retrine/commit/e3c1a11a75b7a1b9a0e5c56443d07457dadbe78a))
* 대기열 편집 훅의 반환값 누락 수정 ([#514](https://github.com/Jo-vani/Retrine/issues/514)) ([2ddef5c](https://github.com/Jo-vani/Retrine/commit/2ddef5c0d9adb1c2140ad17dc153ec621d1333f8))
* 독일어(Deutsch) UI·설정·확장 번역 추가 ([#207](https://github.com/Jo-vani/Retrine/issues/207)) ([da727c6](https://github.com/Jo-vani/Retrine/commit/da727c6f8c10b464d2114e82fc8ea035396c4602))
* 동명이인 인기곡 중복 시 아티스트 애니메이션 아트워크 매칭 개선 ([#362](https://github.com/Jo-vani/Retrine/issues/362)) ([53eb0f8](https://github.com/Jo-vani/Retrine/commit/53eb0f8752628f07ad2ac4b601b46728617b2d47))
* 드로어 선행 아이콘 CALayer 비트맵 즉시 리컬러링 및 지연 레이아웃 보강 ([#429](https://github.com/Jo-vani/Retrine/issues/429)) ([a4a9477](https://github.com/Jo-vani/Retrine/commit/a4a947739358bedcfddc752ce1ee4ded560a1fd0))
* 듣기 통계 상위 아티스트 셀 훅 대상 보정 ([#382](https://github.com/Jo-vani/Retrine/issues/382)) ([f0b1798](https://github.com/Jo-vani/Retrine/commit/f0b179873f0975b9db73ed11a625318eb9fead46))
* 듣기 통계 상위 아티스트 커스텀 사진 재사용 누락 보완 ([#382](https://github.com/Jo-vani/Retrine/issues/382)) ([993774b](https://github.com/Jo-vani/Retrine/commit/993774b17ec803a764a6ca33db59098271e6da86))
* 라디오 LIVE 재생 화면·독립 탭 페이지·지역 방송국 확장 ([#342](https://github.com/Jo-vani/Retrine/issues/342), [#343](https://github.com/Jo-vani/Retrine/issues/343), [#344](https://github.com/Jo-vani/Retrine/issues/344)) ([5716fb8](https://github.com/Jo-vani/Retrine/commit/5716fb865011bb20b432e952c81ea480a82e86be))
* 라디오 재생 시 미니 플레이어 중복 표시 수정 ([#387](https://github.com/Jo-vani/Retrine/issues/387)) ([0497a2d](https://github.com/Jo-vani/Retrine/commit/0497a2d1b6c48ef46e2dc25a70b1c80915778dce))
* 라이브러리로 돌아갈 때 상단 버튼 밀림 수정 ([#537](https://github.com/Jo-vani/Retrine/issues/537)) ([80da7a0](https://github.com/Jo-vani/Retrine/commit/80da7a0267ae24f7cc17f4203e4d391f99103c95))
* 라이트 테마 미니 플레이어 진행 막대 대비 수정 ([#535](https://github.com/Jo-vani/Retrine/issues/535)) ([1cdde42](https://github.com/Jo-vani/Retrine/commit/1cdde421209c96065d6cf3aa2fb3c528489b0613))
* 라이트 테마 재전환 시 UIButton 타이틀 라벨 재귀 크래시 수정 ([#432](https://github.com/Jo-vani/Retrine/issues/432)) ([ded1956](https://github.com/Jo-vani/Retrine/commit/ded19565fee532831200157e0ecaa1becdac71ae))
* 라이트 테마 전체 너비 커버 가림과 초기 어두운 화면 깜빡임 수정 ([#535](https://github.com/Jo-vani/Retrine/issues/535)) ([3681b62](https://github.com/Jo-vani/Retrine/commit/3681b6278c82ecf4d8d400d7d9c5fd4674f8c2b4))
* 라이트 테마 프로필 메뉴 선행 아이콘 대비 및 활동 캐러셀 배경 수정 ([#429](https://github.com/Jo-vani/Retrine/issues/429)) ([6a70ecb](https://github.com/Jo-vani/Retrine/commit/6a70ecb33d03484a3469e74b76328deaffe21c9e))
* 라이트 테마에서 보이지 않던 설정 요소 수정 ([0123fb4](https://github.com/Jo-vani/Retrine/commit/0123fb4b042acd2258e0d728aa9e0bd278811179))
* 레거시 드롭다운 항목 선택 시 220ms 닫힘 대기 제거 ([#512](https://github.com/Jo-vani/Retrine/issues/512)) ([40bc256](https://github.com/Jo-vani/Retrine/commit/40bc256af69064390e7cabd4d6e5adba06b11a36))
* 로컬 네트워크 웹 리모컨 및 실시간 가사 뷰어 추가 ([#169](https://github.com/Jo-vani/Retrine/issues/169)) ([6026086](https://github.com/Jo-vani/Retrine/commit/602608650b8eb963070acdb9fa45bd534f3d37e7))
* 로컬 앨범 음표 아이콘 점멸과 참여 아티스트 누락 수정 ([#447](https://github.com/Jo-vani/Retrine/issues/447)) ([498214a](https://github.com/Jo-vani/Retrine/commit/498214aab652577e766fa9a757c49f03a7f168c3))
* 리다이렉트되는 라디오 방송국 로고 표시 ([#473](https://github.com/Jo-vani/Retrine/issues/473)) ([73d04ae](https://github.com/Jo-vani/Retrine/commit/73d04aefeec59e0956f9cb0674de3baabaafb234))
* 리디자인 미니 플레이어 유리 음영의 직사각형 모서리 노출 수정 ([#361](https://github.com/Jo-vani/Retrine/issues/361)) ([16fabb8](https://github.com/Jo-vani/Retrine/commit/16fabb840af7080fe68daa84235b1c740335a5a1))
* 리디자인 전체 플레이어 진행 막대 커스텀 레일 장착 복구 ([#428](https://github.com/Jo-vani/Retrine/issues/428)) ([f0c95c6](https://github.com/Jo-vani/Retrine/commit/f0c95c6057be904b8c3390638b56fb9ba5113ce9))
* 리디자인 페이지와 탭 바의 탐색·접근성 및 커버 표시 개선 ([7698078](https://github.com/Jo-vani/Retrine/commit/769807868482bd99a412e05d4c2e37cad500ff6e))
* 리디자인 플레이리스트 로딩 행 반투명·테마 대응 채우기 적용 ([#419](https://github.com/Jo-vani/Retrine/issues/419)) ([cc2396b](https://github.com/Jo-vani/Retrine/commit/cc2396b23b68f98851097a4cf997133740b5b023))
* 릴리스 검색 입력 시 배지 깜빡임 수정 및 저장 아이콘 반영 ([#420](https://github.com/Jo-vani/Retrine/issues/420)) ([a6a266c](https://github.com/Jo-vani/Retrine/commit/a6a266cda0f9050f52d968cce42c1fc71a0f2ee3))
* 릴리스 내 검색 결과에 다운로드·보관함 저장 배지 옵션 추가 ([#420](https://github.com/Jo-vani/Retrine/issues/420)) ([1d94fb6](https://github.com/Jo-vani/Retrine/commit/1d94fb6a962e72c7a9cda001b371af7c42fd6de8))
* 릴리스 내 검색 곡 옵션 스캔 시 동적 스크롤 범위 반영 ([#528](https://github.com/Jo-vani/Retrine/issues/528)) ([bec4717](https://github.com/Jo-vani/Retrine/commit/bec4717fe0c9e90ce200fffd414d2e28c0388c96))
* 릴리스 내 검색 미탐색 행을 실제 바인딩과 인덱스 경로로 탐색 ([#528](https://github.com/Jo-vani/Retrine/issues/528)) ([56da679](https://github.com/Jo-vani/Retrine/commit/56da679371a5a6980f52a2dc8219973033c7d885))
* 릴리스 뒤로 스와이프 시 상단 좌측 버튼 위치 유지 ([#336](https://github.com/Jo-vani/Retrine/issues/336)) ([cd92b16](https://github.com/Jo-vani/Retrine/commit/cd92b1679f2260ff9727ee5784693c9d315d8e56))
* 릴리스 스크롤·트랙 배지·액션 행·인기 트랙 접힘 보정 ([#447](https://github.com/Jo-vani/Retrine/issues/447)) ([ce932af](https://github.com/Jo-vani/Retrine/commit/ce932afc1b0ecd1bd40b4d086fcdec2530e0cec9))
* 릴리즈 팝업 텍스트 겹침 및 헤더 스크롤 상단 깜빡임 수정 ([#410](https://github.com/Jo-vani/Retrine/issues/410)) ([c2cabf4](https://github.com/Jo-vani/Retrine/commit/c2cabf4622a74ace188e160e47622128187c7083))
* 메뉴 순서 편집 시 섹션 이동 후 행이 겹쳐 멈추는 현상 수정 ([#338](https://github.com/Jo-vani/Retrine/issues/338)) ([cfa35a1](https://github.com/Jo-vani/Retrine/commit/cfa35a1306da4a9572d704c06f28cb0b08607152))
* 메뉴를 닫자마자 다시 누른 더보기 탭이 사라지던 문제 수정 ([#517](https://github.com/Jo-vani/Retrine/issues/517)) ([cdfc6e6](https://github.com/Jo-vani/Retrine/commit/cdfc6e6a8f01202c7b345667d13acbfe8b662ddf))
* 모드 설정 최적화 모드 아이콘 타일 색상 통일 ([5840a9d](https://github.com/Jo-vani/Retrine/commit/5840a9d9ddc4219078257338ef01310f4931a541))
* 모든 곡 메뉴에서 한 곡만 차단하는 항목 추가 ([a2fc51d](https://github.com/Jo-vani/Retrine/commit/a2fc51db6cc54eced7a07b7d75f4b03e8bc00bbd))
* 목록 스크롤 때 잰 행 높이를 전부 다시 계산하던 문제 수정 ([#347](https://github.com/Jo-vani/Retrine/issues/347)) ([4b13c01](https://github.com/Jo-vani/Retrine/commit/4b13c010c26e61b97187ae84fef811a191e025c3))
* 무대 공연장 이름 잘림과 노래방 문구 수정 ([e2bac45](https://github.com/Jo-vani/Retrine/commit/e2bac450d618235ab98d6567057ea6d7a927c122))
* 무료 계정에서 비표준 플레이어 스타일이 숨겨지는 문제 수정 ([#368](https://github.com/Jo-vani/Retrine/issues/368)) ([2d5146d](https://github.com/Jo-vani/Retrine/commit/2d5146d90de40fb56796cc8518df9fafe62d8d3a))
* 무손실 파일 사용 중에도 음질 배지 표시 유지 ([a7316ca](https://github.com/Jo-vani/Retrine/commit/a7316ca0baa9d73e0cec108d2b67eb2b46cb5855)), closes [#169](https://github.com/Jo-vani/Retrine/issues/169)
* 미니 플레이어 곡 제목·아티스트 미표시 수정 ([#455](https://github.com/Jo-vani/Retrine/issues/455)) ([0541cb0](https://github.com/Jo-vani/Retrine/commit/0541cb00387e510a67e32c8c4f5ad1e0c41f1b0e))
* 미니 플레이어 진행선 캡슐 모서리 클리핑 보정 ([#447](https://github.com/Jo-vani/Retrine/issues/447)) ([a40d2e8](https://github.com/Jo-vani/Retrine/commit/a40d2e8d1a81bad94ba1931edfadd42a2769ea2f))
* 미니 플레이어 진행선 하단 틈·어긋남과 잘림 수정 ([#447](https://github.com/Jo-vani/Retrine/issues/447)) ([6f2f3ae](https://github.com/Jo-vani/Retrine/commit/6f2f3ae00aa0c14c89716d14b6653848ea9ca557))
* 미니플레이어 곡 전환 시 앨범 커버 원형 즉시 유지 ([#417](https://github.com/Jo-vani/Retrine/issues/417)) ([8536f90](https://github.com/Jo-vani/Retrine/commit/8536f909d775d4b7adcda9243f26057b6fe1f214))
* 미니플레이어 곡 전환 시 제목 정렬 밀림 및 제목 변경 수정 ([#401](https://github.com/Jo-vani/Retrine/issues/401)) ([7548317](https://github.com/Jo-vani/Retrine/commit/7548317688c1285410873e1278211e72b27c85f9))
* 미니플레이어 곡 전환 커버·이전 버튼 및 실행 직후 좋아요 버튼 수정 ([#417](https://github.com/Jo-vani/Retrine/issues/417)) ([b548ae0](https://github.com/Jo-vani/Retrine/commit/b548ae0dae24e1f3e24f6f74ee855f6d5ae15f3c))
* 미니플레이어 리퀴드 글래스 질감 및 비율 개선 ([#169](https://github.com/Jo-vani/Retrine/issues/169)) ([12cbba5](https://github.com/Jo-vani/Retrine/commit/12cbba5fcdd81090a7e9838d45b8eff47532eaba))
* 미니플레이어 첫 재생 시 제목 표시 지연 수정 ([#402](https://github.com/Jo-vani/Retrine/issues/402)) ([0dab19c](https://github.com/Jo-vani/Retrine/commit/0dab19c7e9cab9e158ac6a3d6731912d6ca28d2e))
* 미니플레이어 프리셋·자동 테마·시작 애니메이션 및 재시작 바 개선 ([#169](https://github.com/Jo-vani/Retrine/issues/169)) ([e5af685](https://github.com/Jo-vani/Retrine/commit/e5af68523892595b5c4e0051abede3c6a0568dbf))
* 발매 목록 레이아웃·표시 정보 설정 및 디스코그래피 컨트롤 개선 ([#397](https://github.com/Jo-vani/Retrine/issues/397)) ([402a6c4](https://github.com/Jo-vani/Retrine/commit/402a6c43778a8cd6bd715bf0368cbc9d725644ea))
* 발매 유형 변경 시 앨범 헤더·최신 발매·전체 목록 반영 ([#288](https://github.com/Jo-vani/Retrine/issues/288)) ([c142863](https://github.com/Jo-vani/Retrine/commit/c14286390ebbf09fc076180b69dc21efc02c6362))
* 발열 경고 무시와 최적화 모드 해제를 Stage·모션에 반영 ([#500](https://github.com/Jo-vani/Retrine/issues/500)) ([cbf4b22](https://github.com/Jo-vani/Retrine/commit/cbf4b22a82cd0d6a92481b5a7bfbf3930000f930))
* 배경 파티클 미표시 및 페이지 전체 표시 수정 ([#390](https://github.com/Jo-vani/Retrine/issues/390)) ([33bd7ec](https://github.com/Jo-vani/Retrine/commit/33bd7ec5708db4110edd2341e9a3ffee4e4598ce))
* 배경 파티클 오버레이와 홈 추천 카드 스타일 추가 ([#348](https://github.com/Jo-vani/Retrine/issues/348), [#355](https://github.com/Jo-vani/Retrine/issues/355)) ([0d1f031](https://github.com/Jo-vani/Retrine/commit/0d1f031cf8a320587733d31f444a6708b79ac8e5))
* 배경음 믹스와 팟캐스트 무음 구간 줄이기 추가 ([6d46e5a](https://github.com/Jo-vani/Retrine/commit/6d46e5a741b6d047f54bf050976ac0e83d353378)), closes [#169](https://github.com/Jo-vani/Retrine/issues/169)
* 번역 저장소 복구 메타데이터 검증·취소·진행 저장 O(N) 개선 및 모듈 분리 ([4b2093b](https://github.com/Jo-vani/Retrine/commit/4b2093b895f1656b027f71cccf743a8dbdd9b677))
* 보조 가사 및 윤곽선 스타일 완료 채움 유지 ([#338](https://github.com/Jo-vani/Retrine/issues/338)) ([1fe5857](https://github.com/Jo-vani/Retrine/commit/1fe585779b77a55948af68082945fc6af86737e2))
* 비주얼 모드 19종 및 시네마 조명·오프라인 씬 루프 추가 ([1c290e3](https://github.com/Jo-vani/Retrine/commit/1c290e3938dfd14081d1dfc26fa7ca3a53a3a687))
* 비주얼 모드 플레이어 커버·재생 아이콘과 미니 플레이어 대비 수정 ([#473](https://github.com/Jo-vani/Retrine/issues/473)) ([cd00658](https://github.com/Jo-vani/Retrine/commit/cd00658b865572c12c1f7be613c85e12997a6986))
* 비주얼 모드 플레이어 하단 띠·정사각형 커버·이동 버튼 수정 ([#473](https://github.com/Jo-vani/Retrine/issues/473)) ([8ffff91](https://github.com/Jo-vani/Retrine/commit/8ffff9114c3a4024f59f929632256822d38ce09e))
* 비주얼 모드에서 재생 버튼 원판이 처음에 빠지던 문제 수정 ([#473](https://github.com/Jo-vani/Retrine/issues/473)) ([d9a6cab](https://github.com/Jo-vani/Retrine/commit/d9a6cab6a81d8081a79833ff1fe35f64907c8c2b))
* 비활성 상태에서 앨범·플레이리스트 메뉴가 숨은 채 멈추던 문제 수정 ([#517](https://github.com/Jo-vani/Retrine/issues/517)) ([0c41839](https://github.com/Jo-vani/Retrine/commit/0c4183947cc093e26b918dd08ac450773cdeedf1))
* 빈 시트 래퍼 점유·지연 표시 소유권 유지 및 페이지 메뉴 바인딩 정리 ([#517](https://github.com/Jo-vani/Retrine/issues/517)) ([21de27c](https://github.com/Jo-vani/Retrine/commit/21de27cff8eb77b51527a4c504972df6e4801132))
* 사용자 글꼴 사용 시 깊은 물 플레이어 스타일 크래시 수정 ([#363](https://github.com/Jo-vani/Retrine/issues/363)) ([7afd37c](https://github.com/Jo-vani/Retrine/commit/7afd37c7ea1341ac165638dba64ff82a2b3bbb96))
* 사용자 인증서로 Retrine 앱 내 업데이트 지원 ([a9e847b](https://github.com/Jo-vani/Retrine/commit/a9e847b12424d041d83b70e6945527f0584f7efa))
* 사용자 지정 시작 애니메이션 시 기본 스플래시 중복 억제 ([#435](https://github.com/Jo-vani/Retrine/issues/435)) ([8dbb7c1](https://github.com/Jo-vani/Retrine/commit/8dbb7c1bce421e7202b2a2e887fd60bf99dae219))
* 사이드바 길게 누르기 검은 박스 및 테마 글래스 비침 수정 ([#473](https://github.com/Jo-vani/Retrine/issues/473)) ([3b82631](https://github.com/Jo-vani/Retrine/commit/3b826317e0f140c350a3d4d6b5b06145242ece22))
* 색인 막대 터치가 뒤쪽 곡 메뉴로 새는 문제 수정 ([#516](https://github.com/Jo-vani/Retrine/issues/516)) ([cb98c69](https://github.com/Jo-vani/Retrine/commit/cb98c697bd1d7559803aa84f23f6794cba331766))
* 생성 모달 표시 중 검색 탭 전환 시 자동 키보드 포커스 복원 ([#461](https://github.com/Jo-vani/Retrine/issues/461)) ([174c571](https://github.com/Jo-vani/Retrine/commit/174c5712c827a6e6e336252c5be873003b7ab07f))
* 설정 경고 행 테마 갱신 및 아티스트 차단 행 초기 흐리게 표시 수정 ([#530](https://github.com/Jo-vani/Retrine/issues/530)) ([3dd2b5a](https://github.com/Jo-vani/Retrine/commit/3dd2b5a0e693f4b5ed9e33a3de1658dba7e9ce7f))
* 설정 초기화 retrine 키 정리, 재시작 안내, 셰이더 액센트 및 Stage 저메모리 유지 ([#523](https://github.com/Jo-vani/Retrine/issues/523)) ([c1b7ea9](https://github.com/Jo-vani/Retrine/commit/c1b7ea90d13747f7bcc28475e43c7482d7cda28b))
* 설정 초기화 후 선택한 시작 애니메이션이 재생되지 않던 문제 수정 ([#493](https://github.com/Jo-vani/Retrine/issues/493)) ([30d0430](https://github.com/Jo-vani/Retrine/commit/30d0430e020284fcf0b750f49142a4d94b878d93))
* 설정 표시 방식과 글꼴 미리보기, 미니 플레이어 및 Pixie 화면 개선 ([68cc18d](https://github.com/Jo-vani/Retrine/commit/68cc18dc9306f7de4eb30cdbaee2619cc8203fe6))
* 설정 화면 공통 요소와 페이지 정렬 다듬기 ([713ef3d](https://github.com/Jo-vani/Retrine/commit/713ef3d1eae6f018e06365f5954df0d15279da80))
* 설정 화면·비디오 PiP·SponsorBlock 제보 이식 ([bf8f0e2](https://github.com/Jo-vani/Retrine/commit/bf8f0e2c7c893a5b57c6e284d365b50b47f982d8))
* 설정 화면에서 검색 탭 복귀 시 키보드 자동 열기 복원 ([#473](https://github.com/Jo-vani/Retrine/issues/473)) ([e79b608](https://github.com/Jo-vani/Retrine/commit/e79b6084c7bd6035758069061d350f71c66876ac))
* 설정·온보딩·런치 애니메이션 버그·성능 개선 및 SGModPage 정리 ([e8303fb](https://github.com/Jo-vani/Retrine/commit/e8303fb22df2edc7aa79f4fbfc7e88dda0e44a93))
* 세로 영상 포커스 팬의 대기열 첫 탭 취소 수정 ([#351](https://github.com/Jo-vani/Retrine/issues/351)) ([7e7b0e7](https://github.com/Jo-vani/Retrine/commit/7e7b0e7fe9ed0fb13fcffb62386d011d3b269752))
* 셰이더 멀티터치·벤치마크·실시간 갤러리·로고 효과 개선 ([df2ac46](https://github.com/Jo-vani/Retrine/commit/df2ac46dd1b9a2d4b1ad9804a8470eebf212a399))
* 셰이더·모션·잠금화면·PiP·라이브 액티비티 결함 수정 및 최적화 ([0a803fa](https://github.com/Jo-vani/Retrine/commit/0a803fa2c6770e8a1dfaf9746d70a26c0cf1cb60))
* 수록 발매작 보기 헤더·푸터 텍스트 화면 잘림 수정 ([#287](https://github.com/Jo-vani/Retrine/issues/287)) ([960d6f2](https://github.com/Jo-vani/Retrine/commit/960d6f2405f8a042ced3c78df5bc2b9e8a10d0bb))
* 숨긴 발매작이 있는 아티스트 프로필 선반 누락 수정 ([#486](https://github.com/Jo-vani/Retrine/issues/486)) ([23e4a64](https://github.com/Jo-vani/Retrine/commit/23e4a64d528d56dda13a0fc56d252d17006d3a31))
* 숨긴 컴필레이션 필터 선택 시 앱 멈춤 수정 ([#495](https://github.com/Jo-vani/Retrine/issues/495)) ([3ba23b3](https://github.com/Jo-vani/Retrine/commit/3ba23b34d9178f32e475a6a3390f92ba1d3f95fd))
* 숨은 재사용 셀에 가려진 미니 플레이어 곡 정보 수정 ([#480](https://github.com/Jo-vani/Retrine/issues/480)) ([1b59226](https://github.com/Jo-vani/Retrine/commit/1b592262fc2f6ed94c9207508cecc546800f97bb))
* 스크롤 중 플레이리스트가 맨 위로 돌아가던 문제 수정 ([#484](https://github.com/Jo-vani/Retrine/issues/484)) ([9bc30d5](https://github.com/Jo-vani/Retrine/commit/9bc30d5dcf6515ab7581204571afa24cdbe372a7))
* 스크롤한 아티스트 제목이 오른쪽으로 밀리던 문제 수정 ([#512](https://github.com/Jo-vani/Retrine/issues/512)) ([068ca67](https://github.com/Jo-vani/Retrine/commit/068ca673505b56fb87afa82f8df80d0f4c0a06e4)), closes [#503](https://github.com/Jo-vani/Retrine/issues/503)
* 스테이지 활성 시 Dolby Atmos 배지 표시 옵션 추가 ([#498](https://github.com/Jo-vani/Retrine/issues/498)) ([d1585f2](https://github.com/Jo-vani/Retrine/commit/d1585f2ebfa295b4a3b19557400bb5d4f7a89260))
* 시각 모드·강조색 배경 틴트·컨트롤 블러·저전력 최적화 추가 ([fb4eb91](https://github.com/Jo-vani/Retrine/commit/fb4eb91fe8dfb213e366650ee4c439cd7fa9d8b5))
* 시작 애니메이션 앞 Spotify 로고 화면 제거 ([#469](https://github.com/Jo-vani/Retrine/issues/469)) ([92a7b02](https://github.com/Jo-vani/Retrine/commit/92a7b0245b3a0fc460df1673298a9dd7f82aa42f))
* 시작 페이지로 연 탭을 재설계 탭 바에도 강조 ([570a64f](https://github.com/Jo-vani/Retrine/commit/570a64fabc949eb192b3bfd18afb2732badbf711)), closes [#169](https://github.com/Jo-vani/Retrine/issues/169)
* 시작 페이지와 탭·커버 제스처 동작 설정 추가 ([6a5c316](https://github.com/Jo-vani/Retrine/commit/6a5c316792716daf8f62e164feecbc314234379a)), closes [#169](https://github.com/Jo-vani/Retrine/issues/169)
* 시트 메뉴 추가 항목의 아이콘이 처음에 파랗게 보이던 문제 수정 ([#338](https://github.com/Jo-vani/Retrine/issues/338)) ([390b9ed](https://github.com/Jo-vani/Retrine/commit/390b9ed169c26cd66edbd69c7a54db30008321e2))
* 실기기에서 아티스트 로고 효과가 그려지지 않던 문제 수정 ([6e6f2b1](https://github.com/Jo-vani/Retrine/commit/6e6f2b1e1e9fd3b654cf062b829efbceb678e746))
* 실시간 오디오·DSP·셰이더·TTML·취침 타이머·다운로드 결함 수정 ([c6b2877](https://github.com/Jo-vani/Retrine/commit/c6b28772b504d94df9b2cc2624a5d9b647530e32))
* 아이패드 전체 화면 대기열 검색창 정렬 수정 ([#532](https://github.com/Jo-vani/Retrine/issues/532)) ([e320798](https://github.com/Jo-vani/Retrine/commit/e3207980ecdf294004f58994daf7ee18af4a2df2))
* 아이패드 좁은 플레이어 가사 전체화면 전환과 상태줄 튐 수정 ([#532](https://github.com/Jo-vani/Retrine/issues/532)) ([a3790e0](https://github.com/Jo-vani/Retrine/commit/a3790e0930d4db13fce16f936d354760cff35e51))
* 아이패드 패널 축소 커버 시 기본 가사 미리보기 중복 억제 ([#441](https://github.com/Jo-vani/Retrine/issues/441)) ([418c2aa](https://github.com/Jo-vani/Retrine/commit/418c2aacd60d251cee603240b4b04f0b8fc929bd))
* 아티스트 디스코그래피 검색 겹침·메뉴·참여 앨범 수정 ([#292](https://github.com/Jo-vani/Retrine/issues/292)) ([fbb753e](https://github.com/Jo-vani/Retrine/commit/fbb753e32528c10fe25674fe19dbd88e813cfe13))
* 아티스트 디스코그래피 드래그 핸들로 릴리스 순서 변경 지원 ([#467](https://github.com/Jo-vani/Retrine/issues/467)) ([be76a99](https://github.com/Jo-vani/Retrine/commit/be76a99312f4edad3a6d63df63f31d41b1887150))
* 아티스트 디스코그래피 컴필레이션 누락 및 필터 지연 수정 ([#414](https://github.com/Jo-vani/Retrine/issues/414)) ([53e8fb0](https://github.com/Jo-vani/Retrine/commit/53e8fb04463e786d8f2b5125701aa109e82e4e04))
* 아티스트 로고 로딩 중 원본 이름 깜빡임 방지 ([#334](https://github.com/Jo-vani/Retrine/issues/334)) ([91a6569](https://github.com/Jo-vani/Retrine/commit/91a65698e4b774a34564877d59af40b752ca7ebf))
* 아티스트 로고 효과와 헤더 스타일 추가 ([b72a5cb](https://github.com/Jo-vani/Retrine/commit/b72a5cb69d0cbb236e6df23bedcb366731518d12))
* 아티스트 릴리즈 스크롤 시 하단 검은 띠·목록 잘림 수정 ([#410](https://github.com/Jo-vani/Retrine/issues/410)) ([3a7b0a8](https://github.com/Jo-vani/Retrine/commit/3a7b0a8b61efe4c02fcdee2f1f3a02eb6a93f2d4))
* 아티스트 발매 목록 상단 컨트롤 정렬 결정적 배치로 보완 ([#397](https://github.com/Jo-vani/Retrine/issues/397)) ([a6c7df9](https://github.com/Jo-vani/Retrine/commit/a6c7df9f84bae6960f2cff137313429deed06d4e))
* 아티스트 발매작 선택에서 플레이리스트·좋아요·재생목록 일괄 추가 지원 ([#423](https://github.com/Jo-vani/Retrine/issues/423)) ([8acd6fa](https://github.com/Jo-vani/Retrine/commit/8acd6fab5c53d15be4291922eece83047bb1a4a6))
* 아티스트 상단 바·팔로잉 전환 깜빡임·미니플레이어 표지 공백 수정 ([#338](https://github.com/Jo-vani/Retrine/issues/338)) ([7f6f040](https://github.com/Jo-vani/Retrine/commit/7f6f04066def24aeaad4d4c6bfa44dce372747e7))
* 아티스트 인기곡 더 보기·접기 시 레이아웃 캐시 재매핑 ([#424](https://github.com/Jo-vani/Retrine/issues/424)) ([53b861c](https://github.com/Jo-vani/Retrine/commit/53b861ce4ba43b02618a9658a08ef63497c5f786))
* 아티스트 인기곡 분할 접기 시 프리뷰 높이 예약·인계 ([#424](https://github.com/Jo-vani/Retrine/issues/424)) ([117b607](https://github.com/Jo-vani/Retrine/commit/117b60788834422fc8734f57df69f077c79e7c7b))
* 아티스트 인기곡 전환 배치 애니메이션 비활성화 ([#424](https://github.com/Jo-vani/Retrine/issues/424)) ([b964013](https://github.com/Jo-vani/Retrine/commit/b964013024964896233f382cc5d26b0364fc0788))
* 아티스트 좋아요 목록 트랙 더보기 메뉴 외곽선 표시 수정 ([#497](https://github.com/Jo-vani/Retrine/issues/497)) ([75e5433](https://github.com/Jo-vani/Retrine/commit/75e54336f61c5acf4ede04b7f4e44bc6754c9084))
* 아티스트 좋아요 행·커스텀 사진·디스코그래피 표시 수정 ([#447](https://github.com/Jo-vani/Retrine/issues/447)) ([d5e2097](https://github.com/Jo-vani/Retrine/commit/d5e20974bf66256a08aaa9619645cbda57cbf91c))
* 아티스트 좋아요 행의 유리 카드가 사라지는 문제 수정 ([#447](https://github.com/Jo-vani/Retrine/issues/447)) ([ca1a00f](https://github.com/Jo-vani/Retrine/commit/ca1a00f9f0714ca3f20295cf97f0f91f4051ed65))
* 아티스트 중복 발매작 검토·일괄 숨김 추가 ([#464](https://github.com/Jo-vani/Retrine/issues/464)) ([71cc0fc](https://github.com/Jo-vani/Retrine/commit/71cc0fc623d0f1a8c8e3f3419b0c71948542389d))
* 아티스트 최신 발매 선반 중복 표시 수정 ([#476](https://github.com/Jo-vani/Retrine/issues/476)) ([f7b58ba](https://github.com/Jo-vani/Retrine/commit/f7b58baf535f4920f7c61f0272f2dc8773ef34b0))
* 아티스트 커스텀 영상 헤더 시 원본 프로필 사진 유지 옵션 추가 ([#529](https://github.com/Jo-vani/Retrine/issues/529)) ([fbdc34c](https://github.com/Jo-vani/Retrine/commit/fbdc34c6f0cf97e4d81a9144bdb4845575b9e796))
* 아티스트 페이지 로컬 앨범 연결 버튼 표시 토글 추가 ([#504](https://github.com/Jo-vani/Retrine/issues/504)) ([0ea0811](https://github.com/Jo-vani/Retrine/commit/0ea08116f107b9b174d7b6bda1ceb9ededef58f1))
* 아티스트 페이지 진입 시 선택 로고 즉시 표시 ([#334](https://github.com/Jo-vani/Retrine/issues/334)) ([d667f49](https://github.com/Jo-vani/Retrine/commit/d667f499685eeb4752140a53c9f61b3826562c57))
* 아티스트 프로필 뒤로가기 전환 전체에서 상단 검은 띠 숨김 보강 ([#474](https://github.com/Jo-vani/Retrine/issues/474)) ([0388daf](https://github.com/Jo-vani/Retrine/commit/0388daf197bba389c4088902415621e8cc7f433e))
* 아티스트 프로필 스와이프 뒤로가기 시 상단 검은 띠 숨김 ([#474](https://github.com/Jo-vani/Retrine/issues/474)) ([97ea98e](https://github.com/Jo-vani/Retrine/commit/97ea98e574fa001c9ab768f78643e44645d9a49a))
* 아티스트 프로필 최초 진입 시 기본 인기 발매작 노출 방지 ([#327](https://github.com/Jo-vani/Retrine/issues/327)) ([25affbb](https://github.com/Jo-vani/Retrine/commit/25affbbe6baa33a9293a28d9e305d48aee6018fd))
* 아티스트 프로필·앨범 커버 이미지 위치·확대/축소·자르기 지원 ([#463](https://github.com/Jo-vani/Retrine/issues/463)) ([e5dfad2](https://github.com/Jo-vani/Retrine/commit/e5dfad2a2206a38f219490d08cbd2405d8e058e3))
* 아티스트 프로필·전체 발매작 로딩 지연과 불필요한 재탐색 완화 ([#347](https://github.com/Jo-vani/Retrine/issues/347)) ([38637d7](https://github.com/Jo-vani/Retrine/commit/38637d7ed8303644092beabc5a5a42269c0c8707))
* 아티스트·앨범·플레이리스트 UI 결함 4건 수정 ([ed96fb2](https://github.com/Jo-vani/Retrine/commit/ed96fb204d394971eed28a864a2c7c232d117f95))
* 암호 미설정 기기에서 업데이터 인증서 키체인 폴백 추가 ([4a7ea62](https://github.com/Jo-vani/Retrine/commit/4a7ea62e593d5b69d2f9c886bf6ad381ccf27fe3))
* 앨범 CD 연출과 앨범·플레이리스트 헤더 스타일 추가 ([39d0dc9](https://github.com/Jo-vani/Retrine/commit/39d0dc93134b74333f7e14946bd5136dfec06ca6))
* 앨범 검색 다중 선택 원 탭 미작동 수정 ([#378](https://github.com/Jo-vani/Retrine/issues/378)) ([439af06](https://github.com/Jo-vani/Retrine/commit/439af06b34813a45038b794ff96b6167d0462008))
* 앨범 내 검색에서 화면 밖 곡의 More options 메뉴 항상 표시 ([61fc5ee](https://github.com/Jo-vani/Retrine/commit/61fc5ee90d04363ef2a904c6c08c60df674155c7))
* 앨범 다운로드 배지 늘어짐과 첫 스크롤 끊김 개선 ([#476](https://github.com/Jo-vani/Retrine/issues/476)) ([6628564](https://github.com/Jo-vani/Retrine/commit/6628564402085ed3a7f3c9c51abd3dc5e6407cd1))
* 앨범 아트워크 하단 그림자 잘림 수정 ([#395](https://github.com/Jo-vani/Retrine/issues/395)) ([34b6caf](https://github.com/Jo-vani/Retrine/commit/34b6caf11a5f623e62c8c2bbcd59c147a9f0209e))
* 앨범 재생 수 두 줄 고정과 스크롤 끊김 수정 ([#476](https://github.com/Jo-vani/Retrine/issues/476)) ([61811f5](https://github.com/Jo-vani/Retrine/commit/61811f523fa2e411f0cd42282321bb0de5c851b5))
* 앨범 전환 시 이전 추천 조회와 RTL 싱글 칩 보정 ([#446](https://github.com/Jo-vani/Retrine/issues/446)) ([879ec60](https://github.com/Jo-vani/Retrine/commit/879ec604422f37c11ddc47f03b312ba28775db2c))
* 앨범 추천 줄과 다운로드 싱글 필터 추가 ([#446](https://github.com/Jo-vani/Retrine/issues/446)) ([fb90aba](https://github.com/Jo-vani/Retrine/commit/fb90abaa4951956d64b84d7febcf13a414e4e7eb))
* 앨범 트랙 다운로드 배지 우측 배치 및 래핑 간격 보정 ([e9fe288](https://github.com/Jo-vani/Retrine/commit/e9fe288f0105ae3de5e08e59aae038f989e8702e))
* 앨범 트랙 더보기 메뉴 선택 외곽선 행 전체 감쌈 수정 ([#466](https://github.com/Jo-vani/Retrine/issues/466)) ([0121689](https://github.com/Jo-vani/Retrine/commit/0121689c868224c105d70261b6e915608c408dc1))
* 앨범 트랙 행 다운로드·좋아요 아이콘 정렬과 간격 통일 ([#462](https://github.com/Jo-vani/Retrine/issues/462)) ([2333031](https://github.com/Jo-vani/Retrine/commit/2333031cfc7ffc37195cfa26c508e572f6d451f2))
* 앨범 행 줄바꿈 반복 계산으로 멈추던 문제 수정 ([#347](https://github.com/Jo-vani/Retrine/issues/347)) ([3c28224](https://github.com/Jo-vani/Retrine/commit/3c28224eb01c5f0c4b6e71a88a70461aef19c94f))
* 앨범 화면 3버튼 배치·2줄 설명·중립 재생 트랙 하이라이트 추가 ([#445](https://github.com/Jo-vani/Retrine/issues/445)) ([e406c2f](https://github.com/Jo-vani/Retrine/commit/e406c2f7e2b2844d524f928924e29719b8e8ee1c))
* 앨범·팟캐스트·좋아요·검색 페이지 디자인 이식 ([539f51e](https://github.com/Jo-vani/Retrine/commit/539f51e80c6e7e9eab8d756a35379088236ff696))
* 앨범·플레이리스트 더보기 중복 탭 구형 메뉴 노출 및 열림 지연 완화 ([#517](https://github.com/Jo-vani/Retrine/issues/517)) ([b6e5bea](https://github.com/Jo-vani/Retrine/commit/b6e5bea1382ee9da75fa4b53fe5e71148cc2ad44))
* 앨범에서 뒤로 갈 때 상단 검은 띠 수정 ([#537](https://github.com/Jo-vani/Retrine/issues/537)) ([468cfd2](https://github.com/Jo-vani/Retrine/commit/468cfd204cb6d2aee5391559680f5690f8fa2e7c))
* 앨범으로만 받은 곡의 개별 등록 방지 ([#338](https://github.com/Jo-vani/Retrine/issues/338)) ([6489981](https://github.com/Jo-vani/Retrine/commit/6489981e2138284ea6388857a2c12672a7d9efdd))
* 앨범이 보관 중인 곡의 내보내기 복구 ([#338](https://github.com/Jo-vani/Retrine/issues/338)) ([59d0391](https://github.com/Jo-vani/Retrine/commit/59d039180254d419ade667ad84fc2659329cf639))
* 앱 레이아웃 4종·홈 선반 관리·폴더 사진·Fanart 로고 추가 ([acf6b96](https://github.com/Jo-vani/Retrine/commit/acf6b961b0c3b581dabde021fe1980804730ffa8))
* 앱 룩과 테마 사용 시 아트워크 글자색 미복원 수정 ([#354](https://github.com/Jo-vani/Retrine/issues/354)) ([62649f5](https://github.com/Jo-vani/Retrine/commit/62649f564f6fc631bfe088a7cae36c04a1964ce2))
* 앱 복귀 시 풀스크린 스틸과 진행 막대 초기 표시 동기화 ([#376](https://github.com/Jo-vani/Retrine/issues/376)) ([9e6831c](https://github.com/Jo-vani/Retrine/commit/9e6831cc72ee4ad2ad1b5ed4dd545d79d47635a9))
* 앱 설정·진단·내비바·시트 결함 12건 수정 ([de95bc7](https://github.com/Jo-vani/Retrine/commit/de95bc79711b0baf2bb3365ae845824785fa2d37))
* 앱 시작 애니메이션의 간헐적 떨림 수정 ([#473](https://github.com/Jo-vani/Retrine/issues/473)) ([cfaf84e](https://github.com/Jo-vani/Retrine/commit/cfaf84ed107d05b2ece188dd7330f5761f5c0b64))
* 앱 실행 직후 미니 플레이어 진행 막대 크기·위치 어긋남 보정 ([#443](https://github.com/Jo-vani/Retrine/issues/443)) ([2cc9ac5](https://github.com/Jo-vani/Retrine/commit/2cc9ac5de041b956daa681ba9038e61ffaf8fd24))
* 앱 전반 Jam 버튼·메뉴 숨김 설정 추가 ([#396](https://github.com/Jo-vani/Retrine/issues/396)) ([384372d](https://github.com/Jo-vani/Retrine/commit/384372deed3ff9d4c4832e03d8f4b7716d17e768))
* 앱이 비활성일 때 트랙 메뉴가 뜨지 않던 문제 수정 ([#517](https://github.com/Jo-vani/Retrine/issues/517)) ([2a04b10](https://github.com/Jo-vani/Retrine/commit/2a04b10d0e98875469d3184e9b59d9b3b4cb606b))
* 업데이터 타임라인 썸 정렬 및 새 기능 링크 줄바꿈 수정 ([dfc17a1](https://github.com/Jo-vani/Retrine/commit/dfc17a111e425d5648e58e0f73455dd090a983d4))
* 업데이트 화면을 iOS 설정 모양으로 정리 ([41f19a0](https://github.com/Jo-vani/Retrine/commit/41f19a0fb3b2179a4ebddf4592d21a5733e8c184))
* 업스트림 W5-3 리디자인 페이지·탭 바·통계·접근성 개선 포팅 ([3f70810](https://github.com/Jo-vani/Retrine/commit/3f70810ec27035776cc7eb41707a05b9ad1521cd))
* 열려 있는 설정 화면이 테마 변경을 바로 따르게 수정 ([cb77f8b](https://github.com/Jo-vani/Retrine/commit/cb77f8b1c1fc1d86af344f407a4ad698b96ac5f4))
* 오디오 효과 헤드폰 설정 검색 영역 간격 수정 ([#393](https://github.com/Jo-vani/Retrine/issues/393)) ([74acbec](https://github.com/Jo-vani/Retrine/commit/74acbecd7a9edd720bddb8ceafebcad8ac02a1b5))
* 오디오·Sing·Haptics·Lossless·모델 다운로드 결함 수정 및 최적화 ([85beeb3](https://github.com/Jo-vani/Retrine/commit/85beeb32455f1c5eb34dc75c078cdc7e0f8242ea))
* 오디오와 노래방 재생 보정 및 청취 통계 개선 ([f7732a9](https://github.com/Jo-vani/Retrine/commit/f7732a9c642209c9d1f9a89a9b5f1492cd765407))
* 오프라인 컴패니언 지연 로드 시 재탐색 누락 수정 ([#331](https://github.com/Jo-vani/Retrine/issues/331)) ([05528bb](https://github.com/Jo-vani/Retrine/commit/05528bb5d617969ae1859e244b6c93ba11393ab7))
* 온디바이스 AutoMix 편집기·무대 확장·노래방 48kHz 지원 통합 ([a7cda4f](https://github.com/Jo-vani/Retrine/commit/a7cda4f21cf0b2acc9f7b60f4f2afc626edf0663))
* 온보딩 광고 제거·프리미엄 위장 스위치 기본값을 켜기로 변경 ([912412a](https://github.com/Jo-vani/Retrine/commit/912412a1817817682bcb2cdf5e693ff6eb3c7256))
* 외부 리프레시 후 서명 만료일 안내 개선 ([8b2106e](https://github.com/Jo-vani/Retrine/commit/8b2106e8326f9feef92fbf33b17cdec8e4331b69))
* 원격 리스닝 파티 1단계 MVP 릴레이·동기화·UI 추가 ([#352](https://github.com/Jo-vani/Retrine/issues/352)) ([c269642](https://github.com/Jo-vani/Retrine/commit/c269642a3c3b05712fd02d95a2aae6e0342f38e1))
* 음악 인식 뒤 잠금 화면 제어가 끊기던 문제 수정 ([#455](https://github.com/Jo-vani/Retrine/issues/455)) ([7639d69](https://github.com/Jo-vani/Retrine/commit/7639d696405ee1cc4b25383a9f9cb4b19acb4fe4))
* 음원이 같은 컴필레이션도 숨김 후보로 미리 선택 ([#464](https://github.com/Jo-vani/Retrine/issues/464)) ([173ad6b](https://github.com/Jo-vani/Retrine/commit/173ad6be3b11344cc68135553ddc204449f0cc3c))
* 이탈리아어(Italiano) UI·설정·확장 번역 추가 ([db5a6ed](https://github.com/Jo-vani/Retrine/commit/db5a6ed365f1bc997f60899af30d582f79338b9f))
* 인앱 업데이터 리퀴드 글래스 개편 및 준비 신뢰성 개선 ([40a5259](https://github.com/Jo-vani/Retrine/commit/40a5259f7ec142ae819a1962c17df9d7adaadb6c))
* 인앱 업데이터 설정 카드 셰브런 및 값 텍스트 레이아웃 수정 ([#422](https://github.com/Jo-vani/Retrine/issues/422)) ([52db03f](https://github.com/Jo-vani/Retrine/commit/52db03f780b27b838130b8602628609465af668a))
* 인앱 업데이터 인증서 가져오기 실패 원인 수정 ([b8d1c28](https://github.com/Jo-vani/Retrine/commit/b8d1c28fb4e85690d79d28daf82251aa9728b671))
* 인앱 업데이트 설치 시 신뢰 프로필 단계 제거 ([c9b8397](https://github.com/Jo-vani/Retrine/commit/c9b83977d29093b9ee4eb554dcdfc6148c0fa2b8))
* 일반 셀 계층의 드로어 중첩 캐러셀 판별 및 재사용 바인딩 해제 ([#429](https://github.com/Jo-vani/Retrine/issues/429)) ([284f21e](https://github.com/Jo-vani/Retrine/commit/284f21eb022f24dfcd520d6cdacc67a6e9d0cdfd))
* 자동재생 셔플·반복 제한 오해제 제거와 메뉴 반복 통합 ([#513](https://github.com/Jo-vani/Retrine/issues/513)) ([9c3052c](https://github.com/Jo-vani/Retrine/commit/9c3052c157f98a033418dc402e52fd10830090df)), closes [#514](https://github.com/Jo-vani/Retrine/issues/514)
* 작은 화면에서 플레이어 가사 버튼이 열리지 않던 문제 수정 ([#503](https://github.com/Jo-vani/Retrine/issues/503)) ([2f5ff98](https://github.com/Jo-vani/Retrine/commit/2f5ff980a74358c0e9df623b9f677d0fcc119850))
* 작은 화면에서 플레이어 커버가 절반 크기로 줄던 문제 수정 ([#512](https://github.com/Jo-vani/Retrine/issues/512)) ([f070f23](https://github.com/Jo-vani/Retrine/commit/f070f2305c9e9d233bfd3b0ed1413b9c881e901a))
* 잠금화면 Canvas 정지·확대와 가사 전환 커버 깜빡임 수정 ([#404](https://github.com/Jo-vani/Retrine/issues/404)) ([c13e31f](https://github.com/Jo-vani/Retrine/commit/c13e31f6bf571634ebe25d3724fd00461511c3d7))
* 잠금화면 가사에 포스터·레코드·채팅 스타일 추가 ([30baad1](https://github.com/Jo-vani/Retrine/commit/30baad130db9a37cdf226aa6d561b6fa2dddbb69))
* 잠금화면 메타데이터 재전송 경합 수정 ([#376](https://github.com/Jo-vani/Retrine/issues/376)) ([a2717e4](https://github.com/Jo-vani/Retrine/commit/a2717e4bec5f1c3a052302a6ba9cd7605e10d92f))
* 장시간 백그라운드 후 WireGuard 프록시 복구 ([#487](https://github.com/Jo-vani/Retrine/issues/487)) ([7272656](https://github.com/Jo-vani/Retrine/commit/7272656fc3a2bf1695a2a25a8934f7d2839365f2))
* 재생 목록 전환 후 첫 곡 정보 표시 지연 수정 ([#482](https://github.com/Jo-vani/Retrine/issues/482)) ([6f3677d](https://github.com/Jo-vani/Retrine/commit/6f3677dd3ce2a7aae6f3c020553960fe8f09b5a4))
* 재생 중인 곡이 없을 때 탭 바 축소 억제 및 검색창 위치 보정 ([#450](https://github.com/Jo-vani/Retrine/issues/450)) ([4d9a378](https://github.com/Jo-vani/Retrine/commit/4d9a3789993a25d1a0b88c76b06c3e04169cb25c))
* 재설계 UI 외관 설정의 기본 표시 불일치 보정 ([#503](https://github.com/Jo-vani/Retrine/issues/503)) ([4274498](https://github.com/Jo-vani/Retrine/commit/4274498fc9741f0bdbaf11494e8cd87853d3ea73))
* 재설계 검색 결과 외곽선 겹침과 저장 버튼 원형 배경 통일 ([#531](https://github.com/Jo-vani/Retrine/issues/531)) ([63f4d91](https://github.com/Jo-vani/Retrine/commit/63f4d91625d66461896d4a0a39481c80cc0d2a62))
* 재설계 대기열 행 배경 이음새 제거 ([#514](https://github.com/Jo-vani/Retrine/issues/514)) ([58edfc5](https://github.com/Jo-vani/Retrine/commit/58edfc58fdff7a6e933a1fbc8ea8332874af905b))
* 재설계 디스코그래피 진입 시 기존 화면 노출 방지 ([#476](https://github.com/Jo-vani/Retrine/issues/476)) ([21c7a2b](https://github.com/Jo-vani/Retrine/commit/21c7a2b2e1b18d40d57273c237169b8e3aeb9948))
* 재설계 라디오 지금 재생 중 가로·세로 레이아웃 개선 ([#391](https://github.com/Jo-vani/Retrine/issues/391)) ([aac23fc](https://github.com/Jo-vani/Retrine/commit/aac23fc9dc13dc15a41b3f635b14e7c519ffbbfb))
* 재설계 미니플레이어 곡 전환 시 표지·제목 표시 지연 수정 ([#366](https://github.com/Jo-vani/Retrine/issues/366)) ([a8f9411](https://github.com/Jo-vani/Retrine/commit/a8f94115a23545a2802b57e44b5ab76d4ff09adc))
* 재설계 보관함 플레이리스트 항목 기준 확대·축소 전환 지원 ([#439](https://github.com/Jo-vani/Retrine/issues/439)) ([ad05112](https://github.com/Jo-vani/Retrine/commit/ad051125f383c71194491f6ddd01a4159f4823c2))
* 재설계 보관함 화면에 앱 배경색이 적용되지 않던 문제 수정 ([#474](https://github.com/Jo-vani/Retrine/issues/474)) ([a427ffa](https://github.com/Jo-vani/Retrine/commit/a427ffab746637d136ea8b3f9d88893c373f0ecd))
* 재설계 아티스트 결합 선반의 지연 제목 정합과 라이브 숨김 보강 ([#490](https://github.com/Jo-vani/Retrine/issues/490)) ([b0a5c7e](https://github.com/Jo-vani/Retrine/commit/b0a5c7e186c8225139d8c86df3072d4e241e3f2b)), closes [#169](https://github.com/Jo-vani/Retrine/issues/169)
* 재설계 아티스트 결합 캐러셀의 Featuring 제목 감지와 숨김 수정 ([#490](https://github.com/Jo-vani/Retrine/issues/490)) ([a574145](https://github.com/Jo-vani/Retrine/commit/a5741459b5f09f92ea7c8be2363659ba4432a633)), closes [#169](https://github.com/Jo-vani/Retrine/issues/169)
* 재설계 아티스트 페이지 Featuring 섹션 숨김 옵션 추가 ([#490](https://github.com/Jo-vani/Retrine/issues/490)) ([8fc4aa6](https://github.com/Jo-vani/Retrine/commit/8fc4aa6f9b46e10eb88e7e5d9957dc0e80c38ba7)), closes [#169](https://github.com/Jo-vani/Retrine/issues/169)
* 재설계 아티스트 프로필 최근 앨범 중복 표시 수정 ([#476](https://github.com/Jo-vani/Retrine/issues/476)) ([3e99e55](https://github.com/Jo-vani/Retrine/commit/3e99e559ecbd788e37ae60957d5190c0aa343a7b))
* 재설계 앨범 고채도 배경 대비 저하 수정 ([#329](https://github.com/Jo-vani/Retrine/issues/329)) ([2668bbd](https://github.com/Jo-vani/Retrine/commit/2668bbd65462131fea17b2f11f883f1c8de4dc02))
* 재설계 앨범 긴 곡명·재생 수 과도한 줄바꿈 수정 ([#329](https://github.com/Jo-vani/Retrine/issues/329)) ([651c4cd](https://github.com/Jo-vani/Retrine/commit/651c4cd0cc58ff07d6e09ca13c2c5d7cdf4908e9))
* 재설계 앨범 트랙 아티스트 줄바꿈 점프와 재생 수 지연 완화 ([#347](https://github.com/Jo-vani/Retrine/issues/347)) ([85db781](https://github.com/Jo-vani/Retrine/commit/85db781a5ac267f1f21f7dfe04b24e2d6466d84b))
* 재설계 앨범·플레이리스트 아트워크 배경 상하단 어두움 완화 ([#335](https://github.com/Jo-vani/Retrine/issues/335)) ([ab56a38](https://github.com/Jo-vani/Retrine/commit/ab56a38223b148c373a181dbdefeb5cda4e79405))
* 재설계 저장 위치 시트 초기 표시 글리치 수정 ([#518](https://github.com/Jo-vani/Retrine/issues/518)) ([edc301f](https://github.com/Jo-vani/Retrine/commit/edc301fe39b5ad4055c975f60722239308712cdd))
* 재설계 트랙 메뉴에 앨범·공동 아티스트 헤더 표시 ([#378](https://github.com/Jo-vani/Retrine/issues/378)) ([40a2879](https://github.com/Jo-vani/Retrine/commit/40a2879fac0c1d370292bcdb3e312dc6f6edde79))
* 재설계 프로필 사이드 메뉴 불투명 래퍼 배경 투명화 ([#426](https://github.com/Jo-vani/Retrine/issues/426)) ([9b7e6d1](https://github.com/Jo-vani/Retrine/commit/9b7e6d196408977c4ae400189db237e300c3af18))
* 재설계 프로필 사이드 메뉴 유리·AMOLED·강조색 추가 ([#407](https://github.com/Jo-vani/Retrine/issues/407)) ([06e0c9f](https://github.com/Jo-vani/Retrine/commit/06e0c9f0339721c094ef3712058f6d7aecdba421))
* 재설계 프로필 사이드 메뉴에 곡 색상·흐르는 배경 반영 ([#407](https://github.com/Jo-vani/Retrine/issues/407)) ([2fe0450](https://github.com/Jo-vani/Retrine/commit/2fe0450a9d612008ff5f4e35b7af4ea58c19f7c7)), closes [#169](https://github.com/Jo-vani/Retrine/issues/169)
* 재설계 플레이어 가사 가로 모드 버튼 숨김 옵션 추가 ([#389](https://github.com/Jo-vani/Retrine/issues/389)) ([86c0928](https://github.com/Jo-vani/Retrine/commit/86c09288e2de809f201267d476bec778a4085daf))
* 재설계 플레이어 대기열 버튼 터치 영역을 44pt 글리프 기준으로 확장 ([#351](https://github.com/Jo-vani/Retrine/issues/351)) ([424ee0a](https://github.com/Jo-vani/Retrine/commit/424ee0a5e955bf4f8e550131cf21c0236ce66488))
* 재설계 플레이어 메뉴 지연·중복 시트 기본 메뉴 노출 방지 ([#418](https://github.com/Jo-vani/Retrine/issues/418)) ([4807425](https://github.com/Jo-vani/Retrine/commit/4807425fb51172463df4e1d094438b1595d7659e))
* 재설계 플레이어 메뉴의 앨범·아티스트 이동 항목 편집 지원 ([#485](https://github.com/Jo-vani/Retrine/issues/485)) ([6e41869](https://github.com/Jo-vani/Retrine/commit/6e418693056e75bd1c485f60df543f2ab8d485d6))
* 재설계 플레이어 전면 커버 전환 깜빡임·기본 커버 노출 수정 ([#328](https://github.com/Jo-vani/Retrine/issues/328)) ([7ff5054](https://github.com/Jo-vani/Retrine/commit/7ff5054d5b6d5a28d98766ca6a4f1305b09c055e))
* 재설계 플레이어 커버 그림자 정렬과 전체 너비 중복 수정 ([#514](https://github.com/Jo-vani/Retrine/issues/514)) ([a924b5c](https://github.com/Jo-vani/Retrine/commit/a924b5cd3f196f7acdbb686b6d66f55b9164d22d))
* 재설계 플레이어 콤팩트 가사 줄·성능 개선 및 익스텐션 현지화 ([97d025b](https://github.com/Jo-vani/Retrine/commit/97d025b35d67d84a4bd98685ba87b5c1eceb80fd))
* 재설계 플레이어 푸터 버튼 탭이 상위 팬 제스처에 취소되던 문제 수정 ([#351](https://github.com/Jo-vani/Retrine/issues/351)) ([fbcca10](https://github.com/Jo-vani/Retrine/commit/fbcca10168ecd8240b9cdd4765c271b37a17c929))
* 재설계 홈 상단 메뉴 전환 후 팔로잉 잔존 수정 ([#532](https://github.com/Jo-vani/Retrine/issues/532)) ([c24ed1f](https://github.com/Jo-vani/Retrine/commit/c24ed1f767a24aa9af7019b44dca90c247d6d9c6))
* 재설계 홈 상단 바 아래 첫 섹션 여백 확대 ([#386](https://github.com/Jo-vani/Retrine/issues/386)) ([42c209a](https://github.com/Jo-vani/Retrine/commit/42c209a244bce25758742ff7e5f8bea3958f856a))
* 재설계 홈 필터 첫 탭 복귀 및 팔로잉 선택 표시 수정 ([#494](https://github.com/Jo-vani/Retrine/issues/494)) ([6567cd0](https://github.com/Jo-vani/Retrine/commit/6567cd06bd6b5e6ae4438d30bc4cb02fd1125ea2))
* 재설계 화면에서 DJ 제목이 손잡이와 겹치지 않게 수정 ([0416d91](https://github.com/Jo-vani/Retrine/commit/0416d91a7d959237654dde607709908c99120a11))
* 재실행 뒤 모델 다운로드가 끝나지 않던 경쟁 상태 수정 ([637cb07](https://github.com/Jo-vani/Retrine/commit/637cb07a68bf9e2af76a3bf62c45a5b80834c77d))
* 저장 시트 대비·새 플레이리스트 겹침·재열기 밀림 수정 ([#425](https://github.com/Jo-vani/Retrine/issues/425)) ([4951186](https://github.com/Jo-vani/Retrine/commit/4951186903073ea0ae7a0f170983547beeea385f))
* 저장 시트 뒤로가기 중 상단 버튼 겹침 수정 ([#425](https://github.com/Jo-vani/Retrine/issues/425)) ([6611cf2](https://github.com/Jo-vani/Retrine/commit/6611cf297e8c53f452dc5410ba23d17d8783356c))
* 저장 시트 배경 투명도 변화·확장 튐·아이패드 관리 정렬 수정 ([#536](https://github.com/Jo-vani/Retrine/issues/536)) ([2df6a2b](https://github.com/Jo-vani/Retrine/commit/2df6a2b1f55949b29131f765075c53602ec05648))
* 저장 시트 복귀 후 겹침·버튼 잘림 수정 ([#425](https://github.com/Jo-vani/Retrine/issues/425), [#442](https://github.com/Jo-vani/Retrine/issues/442)) ([5bc9776](https://github.com/Jo-vani/Retrine/commit/5bc97761b2f66c64e6ef57cc46c259bd8d3553c6))
* 저장 시트 새 플레이리스트 잘림·관리 배경 수정 ([#425](https://github.com/Jo-vani/Retrine/issues/425), [#442](https://github.com/Jo-vani/Retrine/issues/442)) ([605c4b6](https://github.com/Jo-vani/Retrine/commit/605c4b60d04b059eb695a678b9ad09ceab931811))
* 저장 시트 전환 중 비치던 Spotify 원본 버튼 가림 ([#425](https://github.com/Jo-vani/Retrine/issues/425)) ([d089c4c](https://github.com/Jo-vani/Retrine/commit/d089c4c8749315bce7320f4c2ecf6dd7d7a7d5e2))
* 저장 시트 프리징·공백·관리 화면 겹침 수정 ([#425](https://github.com/Jo-vani/Retrine/issues/425), [#440](https://github.com/Jo-vani/Retrine/issues/440), [#442](https://github.com/Jo-vani/Retrine/issues/442)) ([40047c3](https://github.com/Jo-vani/Retrine/commit/40047c37d0f0d22e02d445ac5b4d52eb8239beb7))
* 저장 시트를 끌어올릴 때 떨림 수정 ([#447](https://github.com/Jo-vani/Retrine/issues/447)) ([c53aef0](https://github.com/Jo-vani/Retrine/commit/c53aef0326062a74681198bbf2f63b746e4870ca))
* 저전력 모드에서 Stage 상태 설명을 재개 조건에 맞게 수정 ([#505](https://github.com/Jo-vani/Retrine/issues/505)) ([5ad26f9](https://github.com/Jo-vani/Retrine/commit/5ad26f9947d7d3cf4c8ce3480c81eef1c89eca5d))
* 저전력·발열 시 CD 커버 회전 및 반사 중지 ([#506](https://github.com/Jo-vani/Retrine/issues/506)) ([04fd781](https://github.com/Jo-vani/Retrine/commit/04fd781db49666e6b47fa37e9d2b972a4ea8cfa3))
* 저전력·발열 시 가사 스크롤 애니메이션 유지 및 발열 기준 상향 ([29f59fe](https://github.com/Jo-vani/Retrine/commit/29f59fe220be73d8a0fefac6a76e32a66e72f0d0))
* 전체 디스코그래피 유형·연도 표시 및 컴필레이션 미리보기 보완 ([#486](https://github.com/Jo-vani/Retrine/issues/486)) ([c87a761](https://github.com/Jo-vani/Retrine/commit/c87a761d1cedfcde8316ba6bf25415d778f72343))
* 전체 플레이어 커버 회수·앱 복귀 시 레이아웃 튐 방지 ([#377](https://github.com/Jo-vani/Retrine/issues/377)) ([7c88a9a](https://github.com/Jo-vani/Retrine/commit/7c88a9a763c38e21ac275fff8650d326f5c8ec7a))
* 전체 화면 애니메이션 커버 하단 블러 및 크롭 동기화 수정 ([#500](https://github.com/Jo-vani/Retrine/issues/500)) ([c0af3ac](https://github.com/Jo-vani/Retrine/commit/c0af3ac69025dfef7fd92658fc246937ff04ae72))
* 전체 화면 클립에서 커버 숨김 시 큰 가사 라인 미표시 수정 ([#472](https://github.com/Jo-vani/Retrine/issues/472)) ([76c05c3](https://github.com/Jo-vani/Retrine/commit/76c05c3df516cc86129ca77d44e6316d9063aee6))
* 접히는 플레이어 카드의 그림자가 유리 위에 그려지던 순서 수정 ([#439](https://github.com/Jo-vani/Retrine/issues/439)) ([759c548](https://github.com/Jo-vani/Retrine/commit/759c548bc549f24d846dc75c151083ff08b85b73))
* 접힌 탭바에서 설정 검색·재시작 바 위치 추적 ([fcf5026](https://github.com/Jo-vani/Retrine/commit/fcf5026fe0c7b727990d94023f4cf0209ec8f8d6))
* 좋아요 표시한 곡 뒤로가기 스와이프 상단 버튼 보정 강화 ([#537](https://github.com/Jo-vani/Retrine/issues/537)) ([e8041d8](https://github.com/Jo-vani/Retrine/commit/e8041d8f52ec3f4674c72cb2cb593e98212eb06c))
* 좋아요 표시한 곡 추가 버튼 리퀴드 글래스 기본 활성화 복구 ([#378](https://github.com/Jo-vani/Retrine/issues/378)) ([f3e9b7f](https://github.com/Jo-vani/Retrine/commit/f3e9b7fcb1645145c20abbf7fd468b3b7ae71cca))
* 좋아요 화면 곡 추가 행 ImageViewHolder 패스로 지연 배경 깜빡임 수정 ([#424](https://github.com/Jo-vani/Retrine/issues/424)) ([ae0a557](https://github.com/Jo-vani/Retrine/commit/ae0a557f31ec5b838298e51cf6c50d658a3047fd))
* 좋아요·플레이리스트 검색 전환 시 상단 버튼 겹침 수정 ([#410](https://github.com/Jo-vani/Retrine/issues/410)) ([0131064](https://github.com/Jo-vani/Retrine/commit/01310647ddf7c609d983bea31ef833bcc69dd5eb))
* 주변 음악 인식 및 실시간 가사 연동 추가 ([#169](https://github.com/Jo-vani/Retrine/issues/169)) ([ec99a9d](https://github.com/Jo-vani/Retrine/commit/ec99a9d9de26175ce3d1c0ee08f2d8677f703971))
* 진단 드라이버의 UIWindow 프레임과 표시 판정 수정 ([#360](https://github.com/Jo-vani/Retrine/issues/360)) ([2d266e5](https://github.com/Jo-vani/Retrine/commit/2d266e5de055296d79fe8175b35ce83cc298c692))
* 집중 모드 아티스트 사진 잘림과 DJ 카드 배경 가림 수정 ([#453](https://github.com/Jo-vani/Retrine/issues/453)) ([e520393](https://github.com/Jo-vani/Retrine/commit/e520393e16865c13805e9a7828352e23917d6dc5))
* 집중 모드 홈 카드 분리 서브트리 재부착 시 갱신 누락 수정 ([#434](https://github.com/Jo-vani/Retrine/issues/434)) ([1b0d95f](https://github.com/Jo-vani/Retrine/commit/1b0d95f4b3cd74aad1de8b65e276a653b861bc33))
* 차단한 곡의 아티스트에 앨범명이 섞이지 않게 수정 ([b90c45d](https://github.com/Jo-vani/Retrine/commit/b90c45d6543f602fb6fab4b0676be59dda5f1cf1)), closes [#169](https://github.com/Jo-vani/Retrine/issues/169)
* 첫 라이트 테마 전환 시 프로필 드로어 라벨 흰색 잔존 수정 ([#432](https://github.com/Jo-vani/Retrine/issues/432)) ([ee24c6a](https://github.com/Jo-vani/Retrine/commit/ee24c6a5ac3339df193bc99af7a413b1b29e1437))
* 커버 URL 차이 및 제목 표기 변형 앨범 중복 병합 ([#336](https://github.com/Jo-vani/Retrine/issues/336)) ([69d0436](https://github.com/Jo-vani/Retrine/commit/69d043694e690544525a69c708d9496be6215605))
* 컴팩트 미니플레이어 접힘 시 양옆 원형 버튼 높이 일치 ([ab6acc1](https://github.com/Jo-vani/Retrine/commit/ab6acc112d34cc6a88fc69c52e95bb4e67bb2d7d))
* 탭 동작 설정 캐시를 제스처 모듈 안으로 이동 ([66889e0](https://github.com/Jo-vani/Retrine/commit/66889e0763f00527b087d224cc27a097138ba894)), closes [#169](https://github.com/Jo-vani/Retrine/issues/169)
* 탭 막대 미리보기 위치와 Apple 탭 바 최소화 동작 수정 ([#532](https://github.com/Jo-vani/Retrine/issues/532)) ([03a11f8](https://github.com/Jo-vani/Retrine/commit/03a11f837dc78f6a7ec17860ecc2420b7616deee))
* 탭바 다층 셰이더와 가사 세부 조절 추가 ([cb59734](https://github.com/Jo-vani/Retrine/commit/cb597346db9ccd084a4a629ce9db2df713bf159b))
* 탭바 셰이더의 캡슐 모서리와 Liquid beads 표시 수정 ([1100677](https://github.com/Jo-vani/Retrine/commit/1100677ffaece6692588ed989034e5cb24d9e84f))
* 테마 사용 시 탭 전환과 뒤로 가기가 느려지던 문제 수정 ([#347](https://github.com/Jo-vani/Retrine/issues/347)) ([dcef64d](https://github.com/Jo-vani/Retrine/commit/dcef64dbda4c8a49594ae00581f7fbbcb8f1d0ee))
* 테마 적용 시 반투명 탭 막대 옵션 추가 ([#492](https://github.com/Jo-vani/Retrine/issues/492)) ([aaf7aba](https://github.com/Jo-vani/Retrine/commit/aaf7abab53005f4eb2fea5ccad30ccf507eca282))
* 테마 활성화 시 전체 화면 커버가 가려지던 문제 수정 ([#530](https://github.com/Jo-vani/Retrine/issues/530)) ([1d3804d](https://github.com/Jo-vani/Retrine/commit/1d3804d9affaca8be67db4f9fd405f08a0d3a7e3))
* 통합 탭바 에디터·다층 셰이더·잠금화면 미리보기·녹화 트림 추가 ([9755169](https://github.com/Jo-vani/Retrine/commit/97551691f5ec7d2670c9c0c15e292119e6c53ad8))
* 트랙 다운로드 배지 간격·하트 저장 아이콘·긴 제목 E 태그 정렬 수정 ([#410](https://github.com/Jo-vani/Retrine/issues/410)) ([556b87f](https://github.com/Jo-vani/Retrine/commit/556b87f22950b2695d6c6f1b4fccb499ec7dd6f2))
* 트랙 메뉴 선택 하이라이트 외곽선 색상 사용자 지정 추가 ([#380](https://github.com/Jo-vani/Retrine/issues/380)) ([616640f](https://github.com/Jo-vani/Retrine/commit/616640f2c709b8b8af68ab3d9e70f3cf241c139d))
* 트랙 메뉴 순서·숨김 반영 및 Lyrics Line 설정 추가 ([#378](https://github.com/Jo-vani/Retrine/issues/378)) ([90aec3b](https://github.com/Jo-vani/Retrine/commit/90aec3b8f1006c50f4aee826c13e93b1be8a95d0))
* 트랙 메뉴 순서·초기 크기·다중 줄 선택 하이라이트 수정 ([#378](https://github.com/Jo-vani/Retrine/issues/378)) ([b043ac2](https://github.com/Jo-vani/Retrine/commit/b043ac2e16e0cecdd78bb1ad0cf176c824d4916a))
* 트랙 메뉴 헤더에 피처링 대신 앨범 대표 아티스트 표시 ([#378](https://github.com/Jo-vani/Retrine/issues/378)) ([1876f81](https://github.com/Jo-vani/Retrine/commit/1876f813d19ba774fa4e50e27c9e3d567172dacb))
* 트랙 발매 목록 중복 제거 및 싱글 탐색 보완 ([#336](https://github.com/Jo-vani/Retrine/issues/336)) ([20443b8](https://github.com/Jo-vani/Retrine/commit/20443b896df5b90d5572d24cdbe64b6ad283d49a))
* 트랙 전환 시 재설계 플레이어 제목 줄 압축 오류 수정 ([#394](https://github.com/Jo-vani/Retrine/issues/394)) ([c0fd03a](https://github.com/Jo-vani/Retrine/commit/c0fd03ab030866b0dabdc4a5991de4b9e13aa28c))
* 팔로잉 발매 진입 깜빡임·스크롤 초기화·2줄 아티스트 떨림 수정 ([#301](https://github.com/Jo-vani/Retrine/issues/301)) ([1c83769](https://github.com/Jo-vani/Retrine/commit/1c8376927a8af5c6573ef8a934d6ec847bf31ff0))
* 팔로잉 선택 중 음악 탭 시 전체로 돌아가는 문제 수정 ([#400](https://github.com/Jo-vani/Retrine/issues/400)) ([8a27d92](https://github.com/Jo-vani/Retrine/commit/8a27d92b79e057c3eae5733a66e46d94bbd18368))
* 팔로잉 필터·발매 카운트다운·AI 배지·파일 앱 열기 추가 ([#169](https://github.com/Jo-vani/Retrine/issues/169)) ([b1af8ad](https://github.com/Jo-vani/Retrine/commit/b1af8ad49ff084455e1197c5bc917c3b11ab67b1))
* 팝업 숨기기 훅의 BOOL 반환값 누락 수정 ([#515](https://github.com/Jo-vani/Retrine/issues/515)) ([2813bc1](https://github.com/Jo-vani/Retrine/commit/2813bc1e6f63f52ed209cca15e521fa64da1c8ea))
* 패키징 번들 서명 동기화 및 아이콘 불일치 안내 추가 ([#501](https://github.com/Jo-vani/Retrine/issues/501)) ([25f4b7f](https://github.com/Jo-vani/Retrine/commit/25f4b7f10b7d4f5cddf9daefbae5ac891eb33417))
* 페이지 메뉴를 닫자마자 누른 트랙 메뉴가 뜨지 않던 문제 수정 ([#517](https://github.com/Jo-vani/Retrine/issues/517)) ([206a834](https://github.com/Jo-vani/Retrine/commit/206a8343a3fab07022e6c3434ccfca94be0bcfba))
* 페이지에서 돌아오는 중에 설정을 검색하면 결과가 사라지던 문제 수정 ([07e6bd8](https://github.com/Jo-vani/Retrine/commit/07e6bd8d57234c8c585d39ee44b05004d68acc86))
* 포커스·갤러리 홈 필터 탭 전환 시 순서 바뀜 수정 ([#412](https://github.com/Jo-vani/Retrine/issues/412)) ([e408405](https://github.com/Jo-vani/Retrine/commit/e4084056ac79e06cfd9725f86b825b3b89bfddbf))
* 프로필 사이드 메뉴 내 요금제 탭 차단 토글 추가 ([#409](https://github.com/Jo-vani/Retrine/issues/409)) ([5cb0dd4](https://github.com/Jo-vani/Retrine/commit/5cb0dd4ee677f8b30201d578d6686770e52e3103))
* 플레이리스트 내 미니플레이어 곡 전환 시 튀는 현상·표지 공백 수정 ([#375](https://github.com/Jo-vani/Retrine/issues/375)) ([3387083](https://github.com/Jo-vani/Retrine/commit/33870837858a5d7a93816d51f91b78fc313faa04))
* 플레이리스트 버튼 목록에서 사라진 정렬 복원 ([#447](https://github.com/Jo-vani/Retrine/issues/447)) ([1a4f059](https://github.com/Jo-vani/Retrine/commit/1a4f059941f585cf0c0b909674de48a3a5d4fece))
* 플레이어 기기 아이콘이 대기열 아이콘 위에 겹치던 문제 수정 ([f02eec9](https://github.com/Jo-vani/Retrine/commit/f02eec9337b138538e007b9015c78e936eba5075))
* 플레이어 닫힘 전환 시 미니 플레이어 블러 정규화 해제 ([#376](https://github.com/Jo-vani/Retrine/issues/376)) ([7209ac2](https://github.com/Jo-vani/Retrine/commit/7209ac26d4327de176efe01afc366790dae752fd))
* 플레이어 대기열·음질 선택·메뉴·볼륨·레트로 스타일 W5-2 이식 ([0847f2c](https://github.com/Jo-vani/Retrine/commit/0847f2c6641e562899fa30ee53f6a0d39e28fe7c))
* 플레이어 미리보기 글자가 배경에 묻히지 않게 수정 ([8a25b49](https://github.com/Jo-vani/Retrine/commit/8a25b49b410e20664f0e72bfd6165dc2f0ce51fc))
* 플레이어 사용자화·다색 라임·가사 영상 공유·후렴구 마커 추가 ([bc559cb](https://github.com/Jo-vani/Retrine/commit/bc559cb40df258318ae1fbceca0b8ff23fdec575))
* 플레이어 스킨 표시 시 하단 탭 스크롤 바를 투명 처리 ([#502](https://github.com/Jo-vani/Retrine/issues/502)) ([42fa90c](https://github.com/Jo-vani/Retrine/commit/42fa90cfcc8ea5c84f420fa714d7e5180f6d0bcf))
* 플레이어 실시간 꾸미기와 가로 화면·미니 플레이어 개선 ([4f92cf3](https://github.com/Jo-vani/Retrine/commit/4f92cf30a52cde5168acb821a63f193544b6b040))
* 플레이어 열기·재진입 시 애니메이션 커버 즉시 표시 ([#479](https://github.com/Jo-vani/Retrine/issues/479)) ([d478d0d](https://github.com/Jo-vani/Retrine/commit/d478d0d364402032614d7230b44ff1eade76be96))
* 플레이어 입체 곡 전환과 드래그 모핑 고도화 ([008186b](https://github.com/Jo-vani/Retrine/commit/008186b8cb71703dff6e857d5778d1d62c6e2950))
* 플레이어 진입 시 행 밖 제목 오프셋으로 제목이 사라지던 문제 수정 ([#356](https://github.com/Jo-vani/Retrine/issues/356)) ([de31c04](https://github.com/Jo-vani/Retrine/commit/de31c046057859da3c8fe627c67e2f465d7d8423))
* 플레이어 커버 빈 공간과 멈춘 일시정지 크기 수정 ([#512](https://github.com/Jo-vani/Retrine/issues/512)) ([43762bc](https://github.com/Jo-vani/Retrine/commit/43762bcc59701c133f6757a2d074f25b8bd93cef))
* 플레이어 하단 가사 소문자 내부 윤곽선 아티팩트 수정 ([#470](https://github.com/Jo-vani/Retrine/issues/470)) ([99de68c](https://github.com/Jo-vani/Retrine/commit/99de68cd700e448147b893712495785963f00e5a))
* 플레이어·미니바·큐·셰이더 결함 수정 및 성능·메모리 최적화 ([023aaf6](https://github.com/Jo-vani/Retrine/commit/023aaf62b169b18ac284fb0b59c03da6d0094bc2))
* 플레이어를 닫은 뒤 긴 화면 스크롤이 튀던 문제 수정 ([#460](https://github.com/Jo-vani/Retrine/issues/460)) ([56dbdd0](https://github.com/Jo-vani/Retrine/commit/56dbdd001f09f7b948521e03dd37ea637b697864))
* 플레이어를 접을 때 색이 한꺼번에 사라지던 전환 수정 ([#439](https://github.com/Jo-vani/Retrine/issues/439)) ([10e2400](https://github.com/Jo-vani/Retrine/commit/10e24008e746188f998827eaea6039ef51cf7c0d))
* 하네스 영수증 캐시에서 불필요한 재실행 원인 제거 ([f9eff61](https://github.com/Jo-vani/Retrine/commit/f9eff6185e54bb9d4884e927c4fcb5bb85e28886))
* 하네스 주석 오탐·템플릿 클론·호스트 선실행·영수증 캐시 구현 ([4bdac5a](https://github.com/Jo-vani/Retrine/commit/4bdac5a909bd15d53fa458bf20a12c57ba174b56))
* 하네스 추가 커밋이 전체 하네스를 고르던 문제 수정 ([9018466](https://github.com/Jo-vani/Retrine/commit/90184668683af9fe17caa9f6457836878a05455c))
* 한 줄 가사를 켜도 전체 화면 클립에서 빠지던 문제 수정 ([#478](https://github.com/Jo-vani/Retrine/issues/478)) ([a49976c](https://github.com/Jo-vani/Retrine/commit/a49976cb488940ece0f3f20e3c071d6e980496e8))
* 행을 고른 직후 ⋯를 다시 누르면 메뉴가 먹통이 되던 문제 수정 ([bec2ab1](https://github.com/Jo-vani/Retrine/commit/bec2ab1fb5aeaad5037683f598e615cb284333f2))
* 호스트 전용 하네스 묶음이 1슬롯만 쓰도록 수정 ([3675dad](https://github.com/Jo-vani/Retrine/commit/3675dad39a947825bca50bdd45f1f3fbf5b9446d))
* 홈 갱신과 재시작 안정성 및 셰이더 팩 가져오기 개선 ([93157bc](https://github.com/Jo-vani/Retrine/commit/93157bc395db2a5b614191f045f5ff00a2c22f02))
* 홈 스크롤 시 섹션 높이 반복 재계산으로 화면이 튀는 문제 수정 ([#447](https://github.com/Jo-vani/Retrine/issues/447)) ([9b98a02](https://github.com/Jo-vani/Retrine/commit/9b98a02e9d951ce4825d8498fee9baecb5bdf11b))
* 홈 음악 탭 고정 선반 여백과 삭제 섹션 간격 보정 ([#448](https://github.com/Jo-vani/Retrine/issues/448)) ([84483cd](https://github.com/Jo-vani/Retrine/commit/84483cd5c3ac889349b34f860babc3aa79a2d20c))
* 홈 탭 복귀 후 상단 헤더 스크롤 추적 복구 ([#449](https://github.com/Jo-vani/Retrine/issues/449)) ([50210a0](https://github.com/Jo-vani/Retrine/commit/50210a05dd53a249921a455e8578fc00f7e35032))
* 홈 팔로잉 연타 중복 마운트·배경 테두리·로딩 지연 개선 ([#333](https://github.com/Jo-vani/Retrine/issues/333)) ([a75c1df](https://github.com/Jo-vani/Retrine/commit/a75c1dffdbca83ce4a4001ad97354fe3d8b52453))
* 홈 편집·라이브러리 4종 레이아웃 및 페이지별 표시 항목 개선 ([e8059c6](https://github.com/Jo-vani/Retrine/commit/e8059c60e74f0015d94246ac72fdf7c322b40261))
* 홈 피드 갱신 후 추천 항목 상단 그라데이션 복구 ([#452](https://github.com/Jo-vani/Retrine/issues/452)) ([bc48627](https://github.com/Jo-vani/Retrine/commit/bc4862746289b0ea4c37b90803f8e8e7f143f839))
* 홈 피드 스크롤 중 지오메트리 일괄 무효화 지연 ([#511](https://github.com/Jo-vani/Retrine/issues/511)) ([061752f](https://github.com/Jo-vani/Retrine/commit/061752fa44f2638e3b1fd7b3db5bd92a8083e30e))
* 홈 피드가 다시 적용돼도 추천 선반 순서 유지 ([#460](https://github.com/Jo-vani/Retrine/issues/460)) ([07671c4](https://github.com/Jo-vani/Retrine/commit/07671c4e928f3830f8dfac1251eed1f9450e9c79))
* 홈 필터 첫 탭 시 ValueChanged 직전 선택 덮어쓰기 방지 ([#494](https://github.com/Jo-vani/Retrine/issues/494)) ([ee6580b](https://github.com/Jo-vani/Retrine/commit/ee6580bdbbd85a8e399a5aa9687387d48c155c51))
* 홈 필터 탭 전환 시 순서 바뀜·중복 표시 수정 ([#398](https://github.com/Jo-vani/Retrine/issues/398)) ([0d3a280](https://github.com/Jo-vani/Retrine/commit/0d3a280a9bd1887da21ea4e13f283d9ea04fd365))
* 홈 헤더 가로 안전 영역 무한 재귀 수정 및 Home 하네스 갱신 ([e16c6ce](https://github.com/Jo-vani/Retrine/commit/e16c6ceef75343a4439097c6d2942abe1a0f63ad))
* 홈·라이브러리·내비바·페이지줌 성능 최적화 및 오류 수정 ([ef4bd1d](https://github.com/Jo-vani/Retrine/commit/ef4bd1df90ef36284c5d9390beb89c338ebab76c))
* 홈과 커버 로드 완료까지 시작 애니메이션 유지 지원 ([#489](https://github.com/Jo-vani/Retrine/issues/489)) ([5d54b7a](https://github.com/Jo-vani/Retrine/commit/5d54b7aab000cff698d287a44ffd59a278a973cc))
* 화면 속 화면 가사 레이아웃·캐시·카라오케·배경 프리셋 개선 ([#169](https://github.com/Jo-vani/Retrine/issues/169)) ([bd99cb7](https://github.com/Jo-vani/Retrine/commit/bd99cb74cd67f88a7725cc13043c644c1469e149))
* 흐르는 배경 일시정지·복귀 시 색상 유지 및 깜빡임 수정 ([#459](https://github.com/Jo-vani/Retrine/issues/459)) ([aae657b](https://github.com/Jo-vani/Retrine/commit/aae657bbee04463309fc731e6e2afa607ed75d41))
* 흰색·무채색 커버에서 자동 강조색이 기본색으로 폴백되던 문제 수정 ([#533](https://github.com/Jo-vani/Retrine/issues/533)) ([b294028](https://github.com/Jo-vani/Retrine/commit/b29402807644d40e3fdc88d055f9bb96bb079d9d))


### Performance

* DJ를 쓰지 않는 대기열의 불필요한 뷰 탐색 생략 ([f3b21b8](https://github.com/Jo-vani/Retrine/commit/f3b21b82daa3715dc95803fda7dec87d2bfff54e))
* 가려진 플레이어의 렌더링과 타이머 중지 ([7ad1716](https://github.com/Jo-vani/Retrine/commit/7ad1716ccc566826283f2b2c22133f9c5ce3b39c))
* 가사 처리 지연과 잠금화면 타이머 반복 제거 ([b9c3b76](https://github.com/Jo-vani/Retrine/commit/b9c3b76633bd5f5984145e30275a30c9ea3c5430))
* 과열 시 노래방 모델 준비 중단과 일시정지 감시 정지 ([3ee74eb](https://github.com/Jo-vani/Retrine/commit/3ee74eb337ddd8cc351b7852418a2b49c309da29))
* 배경 중첩 탐색·아티스트 선제가공·좋아요 반복 순회 완화 ([#338](https://github.com/Jo-vani/Retrine/issues/338)) ([b5fb0c4](https://github.com/Jo-vani/Retrine/commit/b5fb0c4d3a3b54ae014c102efd0db856f8563bd3))
* 셰이더 가사 중복 패스와 갤러리 원문 재처리 제거 ([ff080eb](https://github.com/Jo-vani/Retrine/commit/ff080eb5d3970dde1581a353da947c0f18c47a91))
* 업스트림 W5-1 성능·시작 안정성 개선 포팅 ([77091fb](https://github.com/Jo-vani/Retrine/commit/77091fbc13bcf382f1791bd780a9d48f4a53d4b5))
* 저장 시트를 끄는 동안의 중복 배치 제거 ([#447](https://github.com/Jo-vani/Retrine/issues/447)) ([08afcfc](https://github.com/Jo-vani/Retrine/commit/08afcfc1b6559eb67ef0e2263a81a08d0f7b141d))
* 탭 막대 확장 시 이중 setItems 제거와 미니 플레이어 레이아웃 콜백 통합 ([#507](https://github.com/Jo-vani/Retrine/issues/507)) ([438f4b0](https://github.com/Jo-vani/Retrine/commit/438f4b0c1eb1f2c45537d6ec88da8f4e236a1681))
* 하단 탭 막대 최소화 전환 시 중복 레이아웃과 스타일링 제거 ([#507](https://github.com/Jo-vani/Retrine/issues/507)) ([ac63416](https://github.com/Jo-vani/Retrine/commit/ac63416f4ca6f791420b481c9a4988976dbf85d4))
* 홈 스크롤·페이지 진입 지연과 미캐시 Swift 클래스 조회 수정 ([#338](https://github.com/Jo-vani/Retrine/issues/338)) ([1bd1b1b](https://github.com/Jo-vani/Retrine/commit/1bd1b1bfb94eaeadd9ef62f10f6f2c7cd32551c8))
* 화면 전반의 불필요한 재생·타이머·설정 조회 절감 ([080340a](https://github.com/Jo-vani/Retrine/commit/080340a5bb600312569c07c02c40f0455c3acc99))

## [1.0.5-beta.10](https://github.com/oneulddu/Retrine/compare/v1.0.5-beta.9...v1.0.5-beta.10) (2027-01-01)


### Fixes

* AI 음악 건너뛰기 옵션 추가 ([#488](https://github.com/oneulddu/Retrine/issues/488)) ([ac4b4b6](https://github.com/oneulddu/Retrine/commit/ac4b4b62c936e7af3c8d7e205253eab1f14584a3)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Apple Music 스타일 빠른 프리셋 추가 ([#431](https://github.com/oneulddu/Retrine/issues/431)) ([0c47d59](https://github.com/oneulddu/Retrine/commit/0c47d5908355895ed3f0db6073120b29eb6dbe9e))
* home-tiles 하네스의 SGRStyleTabBar 스텁 갱신 ([#492](https://github.com/oneulddu/Retrine/issues/492)) ([d1e71a5](https://github.com/oneulddu/Retrine/commit/d1e71a5edd34300b85ada03e31e03171e55cb353))
* iOS 16 기본 대기열을 터치하면 종료되던 문제 수정 ([#514](https://github.com/oneulddu/Retrine/issues/514)) ([8b93d88](https://github.com/oneulddu/Retrine/commit/8b93d884844aad66d96f0577ffebff0828ea8303))
* iOS 26 미만 뒤로 버튼 밀림과 낮은 검색창 수정 ([#512](https://github.com/oneulddu/Retrine/issues/512)) ([a2c84c7](https://github.com/oneulddu/Retrine/commit/a2c84c7ce00e75ead31f70afd7b8980fcf94e713))
* iOS 26 미만 뒤로 버튼과 스크롤 제목 어긋남 수정 ([#503](https://github.com/oneulddu/Retrine/issues/503)) ([a7db60a](https://github.com/oneulddu/Retrine/commit/a7db60af88da7703ce8d5b36680098044d2df9fe)), closes [#512](https://github.com/oneulddu/Retrine/issues/512)
* party-relay IPv6·미입장 타임아웃과 Filebin 업로드 보안 강화 ([25ce1df](https://github.com/oneulddu/Retrine/commit/25ce1df1b98bd39e0260825f22acc844916c7da8))
* phone.py iproxy 실행 시 작업 디렉터리를 루트로 고정 ([6000508](https://github.com/oneulddu/Retrine/commit/6000508c036d17f92eb49e779a4341a884e0608d))
* Retrine DJ X 직후 실행 취소 지원 ([#364](https://github.com/oneulddu/Retrine/issues/364)) ([ce8ffa8](https://github.com/oneulddu/Retrine/commit/ce8ffa88ecdd6e537252838fe8dc5f5157b04177))
* Spoof Premium에서 Premium 탭 페이지 등록 유지 ([#514](https://github.com/oneulddu/Retrine/issues/514)) ([38002d0](https://github.com/oneulddu/Retrine/commit/38002d0b45c7165840eeb697fb8233b0e957bb33))
* Spotify의 AI 페르소나 판정으로 AI 음악 건너뛰기 ([#488](https://github.com/oneulddu/Retrine/issues/488)) ([2278d43](https://github.com/oneulddu/Retrine/commit/2278d43238663757e637c2b2524a23b26f245d44)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 가로 모드 큰 가사 영역 확대 및 녹색 버튼·음량 막대 수정 ([#490](https://github.com/oneulddu/Retrine/issues/490)) ([5521c9b](https://github.com/oneulddu/Retrine/commit/5521c9b132f2743a9a6d89cd94e27bf6e68b2266))
* 가로 모드 큰 가사 표시 밀도와 크기 개선 ([#490](https://github.com/oneulddu/Retrine/issues/490)) ([74c6bc8](https://github.com/oneulddu/Retrine/commit/74c6bc884e06aea995d1ec0b3894315f150dee73)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 가사 모드 커버 탭 닫기 및 발열 시 정지 커버 전환 수정 ([#500](https://github.com/oneulddu/Retrine/issues/500)) ([731b525](https://github.com/oneulddu/Retrine/commit/731b5252ff65bbf14b2bbe8911eaa1c495bd290f))
* 검색 결과 비-트랙 저장 버튼 지연 마운트와 열 정렬 수정 ([#531](https://github.com/oneulddu/Retrine/issues/531)) ([2cad931](https://github.com/oneulddu/Retrine/commit/2cad9310297a2a899d593f2ada7edab9e82e3cfb))
* 결합 캐러셀 SupplementaryItemView 셀 상속 인식 보완 ([#490](https://github.com/oneulddu/Retrine/issues/490)) ([d0bd652](https://github.com/oneulddu/Retrine/commit/d0bd652ab7855c850e94835cdcc9ef002636facf)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 곡 제목 탐색 바와 맞춤 장르·무드 필터 추가 ([#465](https://github.com/oneulddu/Retrine/issues/465)) ([6b245e2](https://github.com/oneulddu/Retrine/commit/6b245e254407679936e0b8e5b5dca220c42ef7d4))
* 기기 내 AutoMix 곡 맞춤 전환과 최적의 믹스 순서 추가 ([#509](https://github.com/oneulddu/Retrine/issues/509)) ([0b03c2d](https://github.com/oneulddu/Retrine/commit/0b03c2d787b66bf82d333bd53fbb130d21d892fb))
* 기기 내 AutoMix가 곡이 넘어갈 때 섞이지 않던 문제 수정 ([#509](https://github.com/oneulddu/Retrine/issues/509)) ([56d8716](https://github.com/oneulddu/Retrine/commit/56d8716c4c2a5cf8162c0229a1ce0f57e43da6e1))
* 늦게 온 앨범 추천 줄의 높이를 저작권 줄에 정확히 반영 ([#446](https://github.com/oneulddu/Retrine/issues/446)) ([b630933](https://github.com/oneulddu/Retrine/commit/b630933430fbcc218f977fa3103f2772373a30de))
* 대기열 편집 훅의 반환값 누락 수정 ([#514](https://github.com/oneulddu/Retrine/issues/514)) ([2ddef5c](https://github.com/oneulddu/Retrine/commit/2ddef5c0d9adb1c2140ad17dc153ec621d1333f8))
* 라이브러리로 돌아갈 때 상단 버튼 밀림 수정 ([#537](https://github.com/oneulddu/Retrine/issues/537)) ([80da7a0](https://github.com/oneulddu/Retrine/commit/80da7a0267ae24f7cc17f4203e4d391f99103c95))
* 라이트 테마 미니 플레이어 진행 막대 대비 수정 ([#535](https://github.com/oneulddu/Retrine/issues/535)) ([1cdde42](https://github.com/oneulddu/Retrine/commit/1cdde421209c96065d6cf3aa2fb3c528489b0613))
* 라이트 테마 전체 너비 커버 가림과 초기 어두운 화면 깜빡임 수정 ([#535](https://github.com/oneulddu/Retrine/issues/535)) ([3681b62](https://github.com/oneulddu/Retrine/commit/3681b6278c82ecf4d8d400d7d9c5fd4674f8c2b4))
* 라이트 테마에서 보이지 않던 설정 요소 수정 ([0123fb4](https://github.com/oneulddu/Retrine/commit/0123fb4b042acd2258e0d728aa9e0bd278811179))
* 레거시 드롭다운 항목 선택 시 220ms 닫힘 대기 제거 ([#512](https://github.com/oneulddu/Retrine/issues/512)) ([40bc256](https://github.com/oneulddu/Retrine/commit/40bc256af69064390e7cabd4d6e5adba06b11a36))
* 릴리스 검색 입력 시 배지 깜빡임 수정 및 저장 아이콘 반영 ([#420](https://github.com/oneulddu/Retrine/issues/420)) ([a6a266c](https://github.com/oneulddu/Retrine/commit/a6a266cda0f9050f52d968cce42c1fc71a0f2ee3))
* 릴리스 내 검색 곡 옵션 스캔 시 동적 스크롤 범위 반영 ([#528](https://github.com/oneulddu/Retrine/issues/528)) ([bec4717](https://github.com/oneulddu/Retrine/commit/bec4717fe0c9e90ce200fffd414d2e28c0388c96))
* 릴리스 내 검색 미탐색 행을 실제 바인딩과 인덱스 경로로 탐색 ([#528](https://github.com/oneulddu/Retrine/issues/528)) ([56da679](https://github.com/oneulddu/Retrine/commit/56da679371a5a6980f52a2dc8219973033c7d885))
* 메뉴를 닫자마자 다시 누른 더보기 탭이 사라지던 문제 수정 ([#517](https://github.com/oneulddu/Retrine/issues/517)) ([cdfc6e6](https://github.com/oneulddu/Retrine/commit/cdfc6e6a8f01202c7b345667d13acbfe8b662ddf))
* 발열 경고 무시와 최적화 모드 해제를 Stage·모션에 반영 ([#500](https://github.com/oneulddu/Retrine/issues/500)) ([cbf4b22](https://github.com/oneulddu/Retrine/commit/cbf4b22a82cd0d6a92481b5a7bfbf3930000f930))
* 비활성 상태에서 앨범·플레이리스트 메뉴가 숨은 채 멈추던 문제 수정 ([#517](https://github.com/oneulddu/Retrine/issues/517)) ([0c41839](https://github.com/oneulddu/Retrine/commit/0c4183947cc093e26b918dd08ac450773cdeedf1))
* 빈 시트 래퍼 점유·지연 표시 소유권 유지 및 페이지 메뉴 바인딩 정리 ([#517](https://github.com/oneulddu/Retrine/issues/517)) ([21de27c](https://github.com/oneulddu/Retrine/commit/21de27cff8eb77b51527a4c504972df6e4801132))
* 설정 경고 행 테마 갱신 및 아티스트 차단 행 초기 흐리게 표시 수정 ([#530](https://github.com/oneulddu/Retrine/issues/530)) ([3dd2b5a](https://github.com/oneulddu/Retrine/commit/3dd2b5a0e693f4b5ed9e33a3de1658dba7e9ce7f))
* 설정 화면 공통 요소와 페이지 정렬 다듬기 ([713ef3d](https://github.com/oneulddu/Retrine/commit/713ef3d1eae6f018e06365f5954df0d15279da80))
* 숨긴 발매작이 있는 아티스트 프로필 선반 누락 수정 ([#486](https://github.com/oneulddu/Retrine/issues/486)) ([23e4a64](https://github.com/oneulddu/Retrine/commit/23e4a64d528d56dda13a0fc56d252d17006d3a31))
* 스크롤한 아티스트 제목이 오른쪽으로 밀리던 문제 수정 ([#512](https://github.com/oneulddu/Retrine/issues/512)) ([068ca67](https://github.com/oneulddu/Retrine/commit/068ca673505b56fb87afa82f8df80d0f4c0a06e4)), closes [#503](https://github.com/oneulddu/Retrine/issues/503)
* 스테이지 활성 시 Dolby Atmos 배지 표시 옵션 추가 ([#498](https://github.com/oneulddu/Retrine/issues/498)) ([d1585f2](https://github.com/oneulddu/Retrine/commit/d1585f2ebfa295b4a3b19557400bb5d4f7a89260))
* 아이패드 전체 화면 대기열 검색창 정렬 수정 ([#532](https://github.com/oneulddu/Retrine/issues/532)) ([e320798](https://github.com/oneulddu/Retrine/commit/e3207980ecdf294004f58994daf7ee18af4a2df2))
* 아이패드 좁은 플레이어 가사 전체화면 전환과 상태줄 튐 수정 ([#532](https://github.com/oneulddu/Retrine/issues/532)) ([a3790e0](https://github.com/oneulddu/Retrine/commit/a3790e0930d4db13fce16f936d354760cff35e51))
* 아티스트 좋아요 목록 트랙 더보기 메뉴 외곽선 표시 수정 ([#497](https://github.com/oneulddu/Retrine/issues/497)) ([75e5433](https://github.com/oneulddu/Retrine/commit/75e54336f61c5acf4ede04b7f4e44bc6754c9084))
* 아티스트 중복 발매작 검토·일괄 숨김 추가 ([#464](https://github.com/oneulddu/Retrine/issues/464)) ([71cc0fc](https://github.com/oneulddu/Retrine/commit/71cc0fc623d0f1a8c8e3f3419b0c71948542389d))
* 아티스트 최신 발매 선반 중복 표시 수정 ([#476](https://github.com/oneulddu/Retrine/issues/476)) ([f7b58ba](https://github.com/oneulddu/Retrine/commit/f7b58baf535f4920f7c61f0272f2dc8773ef34b0))
* 아티스트 페이지 로컬 앨범 연결 버튼 표시 토글 추가 ([#504](https://github.com/oneulddu/Retrine/issues/504)) ([0ea0811](https://github.com/oneulddu/Retrine/commit/0ea08116f107b9b174d7b6bda1ceb9ededef58f1))
* 앨범 재생 수 두 줄 고정과 스크롤 끊김 수정 ([#476](https://github.com/oneulddu/Retrine/issues/476)) ([61811f5](https://github.com/oneulddu/Retrine/commit/61811f523fa2e411f0cd42282321bb0de5c851b5))
* 앨범 전환 시 이전 추천 조회와 RTL 싱글 칩 보정 ([#446](https://github.com/oneulddu/Retrine/issues/446)) ([879ec60](https://github.com/oneulddu/Retrine/commit/879ec604422f37c11ddc47f03b312ba28775db2c))
* 앨범 추천 줄과 다운로드 싱글 필터 추가 ([#446](https://github.com/oneulddu/Retrine/issues/446)) ([fb90aba](https://github.com/oneulddu/Retrine/commit/fb90abaa4951956d64b84d7febcf13a414e4e7eb))
* 앨범·플레이리스트 더보기 중복 탭 구형 메뉴 노출 및 열림 지연 완화 ([#517](https://github.com/oneulddu/Retrine/issues/517)) ([b6e5bea](https://github.com/oneulddu/Retrine/commit/b6e5bea1382ee9da75fa4b53fe5e71148cc2ad44))
* 앨범에서 뒤로 갈 때 상단 검은 띠 수정 ([#537](https://github.com/oneulddu/Retrine/issues/537)) ([468cfd2](https://github.com/oneulddu/Retrine/commit/468cfd204cb6d2aee5391559680f5690f8fa2e7c))
* 앱이 비활성일 때 트랙 메뉴가 뜨지 않던 문제 수정 ([#517](https://github.com/oneulddu/Retrine/issues/517)) ([2a04b10](https://github.com/oneulddu/Retrine/commit/2a04b10d0e98875469d3184e9b59d9b3b4cb606b))
* 업데이터 타임라인 썸 정렬 및 새 기능 링크 줄바꿈 수정 ([dfc17a1](https://github.com/oneulddu/Retrine/commit/dfc17a111e425d5648e58e0f73455dd090a983d4))
* 업데이트 화면을 iOS 설정 모양으로 정리 ([41f19a0](https://github.com/oneulddu/Retrine/commit/41f19a0fb3b2179a4ebddf4592d21a5733e8c184))
* 열려 있는 설정 화면이 테마 변경을 바로 따르게 수정 ([cb77f8b](https://github.com/oneulddu/Retrine/commit/cb77f8b1c1fc1d86af344f407a4ad698b96ac5f4))
* 음원이 같은 컴필레이션도 숨김 후보로 미리 선택 ([#464](https://github.com/oneulddu/Retrine/issues/464)) ([173ad6b](https://github.com/oneulddu/Retrine/commit/173ad6be3b11344cc68135553ddc204449f0cc3c))
* 자동재생 셔플·반복 제한 오해제 제거와 메뉴 반복 통합 ([#513](https://github.com/oneulddu/Retrine/issues/513)) ([9c3052c](https://github.com/oneulddu/Retrine/commit/9c3052c157f98a033418dc402e52fd10830090df)), closes [#514](https://github.com/oneulddu/Retrine/issues/514)
* 작은 화면에서 플레이어 가사 버튼이 열리지 않던 문제 수정 ([#503](https://github.com/oneulddu/Retrine/issues/503)) ([2f5ff98](https://github.com/oneulddu/Retrine/commit/2f5ff980a74358c0e9df623b9f677d0fcc119850))
* 작은 화면에서 플레이어 커버가 절반 크기로 줄던 문제 수정 ([#512](https://github.com/oneulddu/Retrine/issues/512)) ([f070f23](https://github.com/oneulddu/Retrine/commit/f070f2305c9e9d233bfd3b0ed1413b9c881e901a))
* 재설계 UI 외관 설정의 기본 표시 불일치 보정 ([#503](https://github.com/oneulddu/Retrine/issues/503)) ([4274498](https://github.com/oneulddu/Retrine/commit/4274498fc9741f0bdbaf11494e8cd87853d3ea73))
* 재설계 검색 결과 외곽선 겹침과 저장 버튼 원형 배경 통일 ([#531](https://github.com/oneulddu/Retrine/issues/531)) ([63f4d91](https://github.com/oneulddu/Retrine/commit/63f4d91625d66461896d4a0a39481c80cc0d2a62))
* 재설계 대기열 행 배경 이음새 제거 ([#514](https://github.com/oneulddu/Retrine/issues/514)) ([58edfc5](https://github.com/oneulddu/Retrine/commit/58edfc58fdff7a6e933a1fbc8ea8332874af905b))
* 재설계 아티스트 결합 선반의 지연 제목 정합과 라이브 숨김 보강 ([#490](https://github.com/oneulddu/Retrine/issues/490)) ([b0a5c7e](https://github.com/oneulddu/Retrine/commit/b0a5c7e186c8225139d8c86df3072d4e241e3f2b)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 재설계 아티스트 결합 캐러셀의 Featuring 제목 감지와 숨김 수정 ([#490](https://github.com/oneulddu/Retrine/issues/490)) ([a574145](https://github.com/oneulddu/Retrine/commit/a5741459b5f09f92ea7c8be2363659ba4432a633)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 재설계 아티스트 페이지 Featuring 섹션 숨김 옵션 추가 ([#490](https://github.com/oneulddu/Retrine/issues/490)) ([8fc4aa6](https://github.com/oneulddu/Retrine/commit/8fc4aa6f9b46e10eb88e7e5d9957dc0e80c38ba7)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 재설계 저장 위치 시트 초기 표시 글리치 수정 ([#518](https://github.com/oneulddu/Retrine/issues/518)) ([edc301f](https://github.com/oneulddu/Retrine/commit/edc301fe39b5ad4055c975f60722239308712cdd))
* 재설계 플레이어 커버 그림자 정렬과 전체 너비 중복 수정 ([#514](https://github.com/oneulddu/Retrine/issues/514)) ([a924b5c](https://github.com/oneulddu/Retrine/commit/a924b5cd3f196f7acdbb686b6d66f55b9164d22d))
* 재설계 홈 상단 메뉴 전환 후 팔로잉 잔존 수정 ([#532](https://github.com/oneulddu/Retrine/issues/532)) ([c24ed1f](https://github.com/oneulddu/Retrine/commit/c24ed1f767a24aa9af7019b44dca90c247d6d9c6))
* 재실행 뒤 모델 다운로드가 끝나지 않던 경쟁 상태 수정 ([637cb07](https://github.com/oneulddu/Retrine/commit/637cb07a68bf9e2af76a3bf62c45a5b80834c77d))
* 저장 시트 배경 투명도 변화·확장 튐·아이패드 관리 정렬 수정 ([#536](https://github.com/oneulddu/Retrine/issues/536)) ([2df6a2b](https://github.com/oneulddu/Retrine/commit/2df6a2b1f55949b29131f765075c53602ec05648))
* 저전력 모드에서 Stage 상태 설명을 재개 조건에 맞게 수정 ([#505](https://github.com/oneulddu/Retrine/issues/505)) ([5ad26f9](https://github.com/oneulddu/Retrine/commit/5ad26f9947d7d3cf4c8ce3480c81eef1c89eca5d))
* 저전력·발열 시 CD 커버 회전 및 반사 중지 ([#506](https://github.com/oneulddu/Retrine/issues/506)) ([04fd781](https://github.com/oneulddu/Retrine/commit/04fd781db49666e6b47fa37e9d2b972a4ea8cfa3))
* 전체 화면 애니메이션 커버 하단 블러 및 크롭 동기화 수정 ([#500](https://github.com/oneulddu/Retrine/issues/500)) ([c0af3ac](https://github.com/oneulddu/Retrine/commit/c0af3ac69025dfef7fd92658fc246937ff04ae72))
* 좋아요 표시한 곡 뒤로가기 스와이프 상단 버튼 보정 강화 ([#537](https://github.com/oneulddu/Retrine/issues/537)) ([e8041d8](https://github.com/oneulddu/Retrine/commit/e8041d8f52ec3f4674c72cb2cb593e98212eb06c))
* 탭 막대 미리보기 위치와 Apple 탭 바 최소화 동작 수정 ([#532](https://github.com/oneulddu/Retrine/issues/532)) ([03a11f8](https://github.com/oneulddu/Retrine/commit/03a11f837dc78f6a7ec17860ecc2420b7616deee))
* 테마 적용 시 반투명 탭 막대 옵션 추가 ([#492](https://github.com/oneulddu/Retrine/issues/492)) ([aaf7aba](https://github.com/oneulddu/Retrine/commit/aaf7abab53005f4eb2fea5ccad30ccf507eca282))
* 테마 활성화 시 전체 화면 커버가 가려지던 문제 수정 ([#530](https://github.com/oneulddu/Retrine/issues/530)) ([1d3804d](https://github.com/oneulddu/Retrine/commit/1d3804d9affaca8be67db4f9fd405f08a0d3a7e3))
* 팝업 숨기기 훅의 BOOL 반환값 누락 수정 ([#515](https://github.com/oneulddu/Retrine/issues/515)) ([2813bc1](https://github.com/oneulddu/Retrine/commit/2813bc1e6f63f52ed209cca15e521fa64da1c8ea))
* 패키징 번들 서명 동기화 및 아이콘 불일치 안내 추가 ([#501](https://github.com/oneulddu/Retrine/issues/501)) ([25f4b7f](https://github.com/oneulddu/Retrine/commit/25f4b7f10b7d4f5cddf9daefbae5ac891eb33417))
* 페이지 메뉴를 닫자마자 누른 트랙 메뉴가 뜨지 않던 문제 수정 ([#517](https://github.com/oneulddu/Retrine/issues/517)) ([206a834](https://github.com/oneulddu/Retrine/commit/206a8343a3fab07022e6c3434ccfca94be0bcfba))
* 페이지에서 돌아오는 중에 설정을 검색하면 결과가 사라지던 문제 수정 ([07e6bd8](https://github.com/oneulddu/Retrine/commit/07e6bd8d57234c8c585d39ee44b05004d68acc86))
* 플레이어 미리보기 글자가 배경에 묻히지 않게 수정 ([8a25b49](https://github.com/oneulddu/Retrine/commit/8a25b49b410e20664f0e72bfd6165dc2f0ce51fc))
* 플레이어 스킨 표시 시 하단 탭 스크롤 바를 투명 처리 ([#502](https://github.com/oneulddu/Retrine/issues/502)) ([42fa90c](https://github.com/oneulddu/Retrine/commit/42fa90cfcc8ea5c84f420fa714d7e5180f6d0bcf))
* 플레이어 커버 빈 공간과 멈춘 일시정지 크기 수정 ([#512](https://github.com/oneulddu/Retrine/issues/512)) ([43762bc](https://github.com/oneulddu/Retrine/commit/43762bcc59701c133f6757a2d074f25b8bd93cef))
* 홈 피드 스크롤 중 지오메트리 일괄 무효화 지연 ([#511](https://github.com/oneulddu/Retrine/issues/511)) ([061752f](https://github.com/oneulddu/Retrine/commit/061752fa44f2638e3b1fd7b3db5bd92a8083e30e))
* 홈과 커버 로드 완료까지 시작 애니메이션 유지 지원 ([#489](https://github.com/oneulddu/Retrine/issues/489)) ([5d54b7a](https://github.com/oneulddu/Retrine/commit/5d54b7aab000cff698d287a44ffd59a278a973cc))
* 흰색·무채색 커버에서 자동 강조색이 기본색으로 폴백되던 문제 수정 ([#533](https://github.com/oneulddu/Retrine/issues/533)) ([b294028](https://github.com/oneulddu/Retrine/commit/b29402807644d40e3fdc88d055f9bb96bb079d9d))


### Performance

* 탭 막대 확장 시 이중 setItems 제거와 미니 플레이어 레이아웃 콜백 통합 ([#507](https://github.com/oneulddu/Retrine/issues/507)) ([438f4b0](https://github.com/oneulddu/Retrine/commit/438f4b0c1eb1f2c45537d6ec88da8f4e236a1681))
* 하단 탭 막대 최소화 전환 시 중복 레이아웃과 스타일링 제거 ([#507](https://github.com/oneulddu/Retrine/issues/507)) ([ac63416](https://github.com/oneulddu/Retrine/commit/ac63416f4ca6f791420b481c9a4988976dbf85d4))

<!-- en -->
**English**

### Fixes

* Added option to skip AI music ([#488](https://github.com/oneulddu/Retrine/issues/488)) ([ac4b4b6](https://github.com/oneulddu/Retrine/commit/ac4b4b62c936e7af3c8d7e205253eab1f14584a3)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Added Apple Music-style quick presets ([#431](https://github.com/oneulddu/Retrine/issues/431)) ([0c47d59](https://github.com/oneulddu/Retrine/commit/0c47d5908355895ed3f0db6073120b29eb6dbe9e))
* Update SGRStyleTabBar stub in the home-tiles harness ([#492](https://github.com/oneulddu/Retrine/issues/492)) ([d1e71a5](https://github.com/oneulddu/Retrine/commit/d1e71a5edd34300b85ada03e31e03171e55cb353))
* Fixed a crash when tapping the default queue on iOS 16 ([#514](https://github.com/oneulddu/Retrine/issues/514)) ([8b93d88](https://github.com/oneulddu/Retrine/commit/8b93d884844aad66d96f0577ffebff0828ea8303))
* Fixed back button shifting and low search bar below iOS 26 ([#512](https://github.com/oneulddu/Retrine/issues/512)) ([a2c84c7](https://github.com/oneulddu/Retrine/commit/a2c84c7ce00e75ead31f70afd7b8980fcf94e713))
* Fixed misalignment between the back button and scrolled title on iOS below 26 ([#503](https://github.com/oneulddu/Retrine/issues/503)) ([a7db60a](https://github.com/oneulddu/Retrine/commit/a7db60af88da7703ce8d5b36680098044d2df9fe)), closes [#512](https://github.com/oneulddu/Retrine/issues/512)
* party-relay IPv6, non-entry timeout, and enhanced Filebin upload security ([25ce1df](https://github.com/oneulddu/Retrine/commit/25ce1df1b98bd39e0260825f22acc844916c7da8))
* Fix working directory to root when running iproxy in phone.py ([6000508](https://github.com/oneulddu/Retrine/commit/6000508c036d17f92eb49e779a4341a884e0608d))
* Support undo immediately after Retrine DJ X ([#364](https://github.com/oneulddu/Retrine/issues/364)) ([ce8ffa8](https://github.com/oneulddu/Retrine/commit/ce8ffa88ecdd6e537252838fe8dc5f5157b04177))
* Keep Premium tab page registered in Spoof Premium ([#514](https://github.com/oneulddu/Retrine/issues/514)) ([38002d0](https://github.com/oneulddu/Retrine/commit/38002d0b45c7165840eeb697fb8233b0e957bb33))
* Skip AI music based on Spotify's AI persona detection ([#488](https://github.com/oneulddu/Retrine/issues/488)) ([2278d43](https://github.com/oneulddu/Retrine/commit/2278d43238663757e637c2b2524a23b26f245d44)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Expanded the large lyrics area in landscape mode and fixed the green button and volume bar ([#490](https://github.com/oneulddu/Retrine/issues/490)) ([5521c9b](https://github.com/oneulddu/Retrine/commit/5521c9b132f2743a9a6d89cd94e27bf6e68b2266))
* Improved display density and size for large lyrics in landscape mode ([#490](https://github.com/oneulddu/Retrine/issues/490)) ([74c6bc8](https://github.com/oneulddu/Retrine/commit/74c6bc884e06aea995d1ec0b3894315f150dee73)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Fixed tap-to-close cover in lyrics mode and static cover switching during overheating ([#500](https://github.com/oneulddu/Retrine/issues/500)) ([731b525](https://github.com/oneulddu/Retrine/commit/731b5252ff65bbf14b2bbe8911eaa1c495bd290f))
* Fixed save button mount delay and column alignment for non-track search results ([#531](https://github.com/oneulddu/Retrine/issues/531)) ([2cad931](https://github.com/oneulddu/Retrine/commit/2cad9310297a2a899d593f2ada7edab9e82e3cfb))
* Improved SupplementaryItemView cell inheritance recognition in combined carousels ([#490](https://github.com/oneulddu/Retrine/issues/490)) ([d0bd652](https://github.com/oneulddu/Retrine/commit/d0bd652ab7855c850e94835cdcc9ef002636facf)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Added a song title search bar and custom genre/mood filters ([#465](https://github.com/oneulddu/Retrine/issues/465)) ([6b245e2](https://github.com/oneulddu/Retrine/commit/6b245e254407679936e0b8e5b5dca220c42ef7d4))
* Added on-device AutoMix custom track transitions and optimal mix ordering ([#509](https://github.com/oneulddu/Retrine/issues/509)) ([0b03c2d](https://github.com/oneulddu/Retrine/commit/0b03c2d787b66bf82d333bd53fbb130d21d892fb))
* Fixed an issue where on-device AutoMix did not mix tracks during transitions ([#509](https://github.com/oneulddu/Retrine/issues/509)) ([56d8716](https://github.com/oneulddu/Retrine/commit/56d8716c4c2a5cf8162c0229a1ce0f57e43da6e1))
* Accurately reflect late-loading album recommendation row height in the copyright row ([#446](https://github.com/oneulddu/Retrine/issues/446)) ([b630933](https://github.com/oneulddu/Retrine/commit/b630933430fbcc218f977fa3103f2772373a30de))
* Fix missing return value in queue edit hook ([#514](https://github.com/oneulddu/Retrine/issues/514)) ([2ddef5c](https://github.com/oneulddu/Retrine/commit/2ddef5c0d9adb1c2140ad17dc153ec621d1333f8))
* Fixed top buttons shifting when returning to the library ([#537](https://github.com/oneulddu/Retrine/issues/537)) ([80da7a0](https://github.com/oneulddu/Retrine/commit/80da7a0267ae24f7cc17f4203e4d391f99103c95))
* Fixed mini player progress bar contrast in light theme ([#535](https://github.com/oneulddu/Retrine/issues/535)) ([1cdde42](https://github.com/oneulddu/Retrine/commit/1cdde421209c96065d6cf3aa2fb3c528489b0613))
* Fixed full-width cover obscuration in light theme and initial dark screen flicker ([#535](https://github.com/oneulddu/Retrine/issues/535)) ([3681b62](https://github.com/oneulddu/Retrine/commit/3681b6278c82ecf4d8d400d7d9c5fd4674f8c2b4))
* Fixed settings elements that were not visible in light theme ([0123fb4](https://github.com/oneulddu/Retrine/commit/0123fb4b042acd2258e0d728aa9e0bd278811179))
* Removed the 220ms close delay when selecting a legacy dropdown item ([#512](https://github.com/oneulddu/Retrine/issues/512)) ([40bc256](https://github.com/oneulddu/Retrine/commit/40bc256af69064390e7cabd4d6e5adba06b11a36))
* Fixed badge flickering during release search input and updated the save icon ([#420](https://github.com/oneulddu/Retrine/issues/420)) ([a6a266c](https://github.com/oneulddu/Retrine/commit/a6a266cda0f9050f52d968cce42c1fc71a0f2ee3))
* Reflect dynamic scroll ranges when scanning track options in in-release search ([#528](https://github.com/oneulddu/Retrine/issues/528)) ([bec4717](https://github.com/oneulddu/Retrine/commit/bec4717fe0c9e90ce200fffd414d2e28c0388c96))
* Traverse unsearched rows in in-release search using actual bindings and index paths ([#528](https://github.com/oneulddu/Retrine/issues/528)) ([56da679](https://github.com/oneulddu/Retrine/commit/56da679371a5a6980f52a2dc8219973033c7d885))
* Fixed an issue where tapping the More tab immediately after closing a menu caused it to disappear ([#517](https://github.com/oneulddu/Retrine/issues/517)) ([cdfc6e6](https://github.com/oneulddu/Retrine/commit/cdfc6e6a8f01202c7b345667d13acbfe8b662ddf))
* Applied ignoring overheating warnings and disabling optimization mode to Stage and Motion. ([#500](https://github.com/oneulddu/Retrine/issues/500)) ([cbf4b22](https://github.com/oneulddu/Retrine/commit/cbf4b22a82cd0d6a92481b5a7bfbf3930000f930))
* Fixed an issue where album and playlist menus froze while hidden in an inactive state ([#517](https://github.com/oneulddu/Retrine/issues/517)) ([0c41839](https://github.com/oneulddu/Retrine/commit/0c4183947cc093e26b918dd08ac450773cdeedf1))
* Maintained empty sheet wrapper occupancy and delayed presentation ownership, and cleaned up page menu bindings ([#517](https://github.com/oneulddu/Retrine/issues/517)) ([21de27c](https://github.com/oneulddu/Retrine/commit/21de27cff8eb77b51527a4c504972df6e4801132))
* Updated settings warning row theme and fixed initial blur on blocked artist rows. ([#530](https://github.com/oneulddu/Retrine/issues/530)) ([3dd2b5a](https://github.com/oneulddu/Retrine/commit/3dd2b5a0e693f4b5ed9e33a3de1658dba7e9ce7f))
* Refined shared elements and page alignment across settings ([713ef3d](https://github.com/oneulddu/Retrine/commit/713ef3d1eae6f018e06365f5954df0d15279da80))
* Fixed missing artist profile shelf for artists with hidden releases ([#486](https://github.com/oneulddu/Retrine/issues/486)) ([23e4a64](https://github.com/oneulddu/Retrine/commit/23e4a64d528d56dda13a0fc56d252d17006d3a31))
* Fixed an issue where the scrolled artist title shifted to the right ([#512](https://github.com/oneulddu/Retrine/issues/512)) ([068ca67](https://github.com/oneulddu/Retrine/commit/068ca673505b56fb87afa82f8df80d0f4c0a06e4)), closes [#503](https://github.com/oneulddu/Retrine/issues/503)
* Added an option to display the Dolby Atmos badge when Stage is active ([#498](https://github.com/oneulddu/Retrine/issues/498)) ([d1585f2](https://github.com/oneulddu/Retrine/commit/d1585f2ebfa295b4a3b19557400bb5d4f7a89260))
* Fixed the search bar alignment in the full-screen queue on iPad. ([#532](https://github.com/oneulddu/Retrine/issues/532)) ([e320798](https://github.com/oneulddu/Retrine/commit/e3207980ecdf294004f58994daf7ee18af4a2df2))
* Fixed full-screen lyrics transition and status bar jumping in the iPad compact player. ([#532](https://github.com/oneulddu/Retrine/issues/532)) ([a3790e0](https://github.com/oneulddu/Retrine/commit/a3790e0930d4db13fce16f936d354760cff35e51))
* Fixed the border display of the track More menu in the artist likes list. ([#497](https://github.com/oneulddu/Retrine/issues/497)) ([75e5433](https://github.com/oneulddu/Retrine/commit/75e54336f61c5acf4ede04b7f4e44bc6754c9084))
* Added review and bulk hiding for duplicate artist releases ([#464](https://github.com/oneulddu/Retrine/issues/464)) ([71cc0fc](https://github.com/oneulddu/Retrine/commit/71cc0fc623d0f1a8c8e3f3419b0c71948542389d))
* Fixed duplicate display on the artist latest releases shelf. ([#476](https://github.com/oneulddu/Retrine/issues/476)) ([f7b58ba](https://github.com/oneulddu/Retrine/commit/f7b58baf535f4920f7c61f0272f2dc8773ef34b0))
* Added a toggle to display the local album link button on the artist page ([#504](https://github.com/oneulddu/Retrine/issues/504)) ([0ea0811](https://github.com/oneulddu/Retrine/commit/0ea08116f107b9b174d7b6bda1ceb9ededef58f1))
* Fixed album play count to two lines and resolved scroll stuttering ([#476](https://github.com/oneulddu/Retrine/issues/476)) ([61811f5](https://github.com/oneulddu/Retrine/commit/61811f523fa2e411f0cd42282321bb0de5c851b5))
* Fix previous recommendation queries and RTL single chips when switching albums ([#446](https://github.com/oneulddu/Retrine/issues/446)) ([879ec60](https://github.com/oneulddu/Retrine/commit/879ec604422f37c11ddc47f03b312ba28775db2c))
* Add album recommendation row and downloaded singles filter ([#446](https://github.com/oneulddu/Retrine/issues/446)) ([fb90aba](https://github.com/oneulddu/Retrine/commit/fb90abaa4951956d64b84d7febcf13a414e4e7eb))
* Mitigated legacy menu exposure and opening delays when repeatedly tapping More on albums and playlists ([#517](https://github.com/oneulddu/Retrine/issues/517)) ([b6e5bea](https://github.com/oneulddu/Retrine/commit/b6e5bea1382ee9da75fa4b53fe5e71148cc2ad44))
* Fixed the top black bar when navigating back from an album ([#537](https://github.com/oneulddu/Retrine/issues/537)) ([468cfd2](https://github.com/oneulddu/Retrine/commit/468cfd204cb6d2aee5391559680f5690f8fa2e7c))
* Fixed an issue where the track menu did not appear when the app was inactive ([#517](https://github.com/oneulddu/Retrine/issues/517)) ([2a04b10](https://github.com/oneulddu/Retrine/commit/2a04b10d0e98875469d3184e9b59d9b3b4cb606b))
* Fixed updater timeline thumb alignment and line breaks for new feature links ([dfc17a1](https://github.com/oneulddu/Retrine/commit/dfc17a111e425d5648e58e0f73455dd090a983d4))
* Restyled the update screen to match iOS settings ([41f19a0](https://github.com/oneulddu/Retrine/commit/41f19a0fb3b2179a4ebddf4592d21a5733e8c184))
* Fixed open settings screens to immediately reflect theme changes ([cb77f8b](https://github.com/oneulddu/Retrine/commit/cb77f8b1c1fc1d86af344f407a4ad698b96ac5f4))
* Pre-selected compilations with identical audio as hide candidates ([#464](https://github.com/oneulddu/Retrine/issues/464)) ([173ad6b](https://github.com/oneulddu/Retrine/commit/173ad6be3b11344cc68135553ddc204449f0cc3c))
* Fix accidental clearing of autoplay shuffle/repeat restrictions and integrate menu repeat ([#513](https://github.com/oneulddu/Retrine/issues/513)) ([9c3052c](https://github.com/oneulddu/Retrine/commit/9c3052c157f98a033418dc402e52fd10830090df)), closes [#514](https://github.com/oneulddu/Retrine/issues/514)
* Fix player lyrics button not opening on small screens ([#503](https://github.com/oneulddu/Retrine/issues/503)) ([2f5ff98](https://github.com/oneulddu/Retrine/commit/2f5ff980a74358c0e9df623b9f677d0fcc119850))
* Fixed player cover shrinking to half size on small screens ([#512](https://github.com/oneulddu/Retrine/issues/512)) ([f070f23](https://github.com/oneulddu/Retrine/commit/f070f2305c9e9d233bfd3b0ed1413b9c881e901a))
* Fixed default display discrepancies in redesigned UI appearance settings ([#503](https://github.com/oneulddu/Retrine/issues/503)) ([4274498](https://github.com/oneulddu/Retrine/commit/4274498fc9741f0bdbaf11494e8cd87853d3ea73))
* Fixed overlapping outlines and standardized circular save button backgrounds in redesigned search results ([#531](https://github.com/oneulddu/Retrine/issues/531)) ([63f4d91](https://github.com/oneulddu/Retrine/commit/63f4d91625d66461896d4a0a39481c80cc0d2a62))
* Removed background seams in redesigned queue rows ([#514](https://github.com/oneulddu/Retrine/issues/514)) ([58edfc5](https://github.com/oneulddu/Retrine/commit/58edfc58fdff7a6e933a1fbc8ea8332874af905b))
* Improved delayed title matching and live hiding in redesigned artist combined shelves ([#490](https://github.com/oneulddu/Retrine/issues/490)) ([b0a5c7e](https://github.com/oneulddu/Retrine/commit/b0a5c7e186c8225139d8c86df3072d4e241e3f2b)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Fixed Featuring title detection and hiding in redesigned artist combined carousels ([#490](https://github.com/oneulddu/Retrine/issues/490)) ([a574145](https://github.com/oneulddu/Retrine/commit/a5741459b5f09f92ea7c8be2363659ba4432a633)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Added an option to hide the Featuring section on redesigned artist pages ([#490](https://github.com/oneulddu/Retrine/issues/490)) ([8fc4aa6](https://github.com/oneulddu/Retrine/commit/8fc4aa6f9b46e10eb88e7e5d9957dc0e80c38ba7)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Fixed an initial display glitch on the redesigned save location sheet. ([#518](https://github.com/oneulddu/Retrine/issues/518)) ([edc301f](https://github.com/oneulddu/Retrine/commit/edc301fe39b5ad4055c975f60722239308712cdd))
* Fix cover shadow alignment and full-width duplication in redesigned player ([#514](https://github.com/oneulddu/Retrine/issues/514)) ([a924b5c](https://github.com/oneulddu/Retrine/commit/a924b5cd3f196f7acdbb686b6d66f55b9164d22d))
* Fixed an issue where Following persisted after switching the top menu on the redesigned Home. ([#532](https://github.com/oneulddu/Retrine/issues/532)) ([c24ed1f](https://github.com/oneulddu/Retrine/commit/c24ed1f767a24aa9af7019b44dca90c247d6d9c6))
* Fixed a race condition where model downloads did not finish after restarting ([637cb07](https://github.com/oneulddu/Retrine/commit/637cb07a68bf9e2af76a3bf62c45a5b80834c77d))
* Fixed save sheet background opacity transitions, expansion jitter, and iPad management alignment. ([#536](https://github.com/oneulddu/Retrine/issues/536)) ([2df6a2b](https://github.com/oneulddu/Retrine/commit/2df6a2b1f55949b29131f765075c53602ec05648))
* Updated the Stage status description in Low Power Mode to match resume conditions ([#505](https://github.com/oneulddu/Retrine/issues/505)) ([5ad26f9](https://github.com/oneulddu/Retrine/commit/5ad26f9947d7d3cf4c8ce3480c81eef1c89eca5d))
* Stop CD cover rotation and reflection during low power or overheating. ([#506](https://github.com/oneulddu/Retrine/issues/506)) ([04fd781](https://github.com/oneulddu/Retrine/commit/04fd781db49666e6b47fa37e9d2b972a4ea8cfa3))
* Fixed bottom blur and crop synchronization for full-screen animated covers ([#500](https://github.com/oneulddu/Retrine/issues/500)) ([c0af3ac](https://github.com/oneulddu/Retrine/commit/c0af3ac69025dfef7fd92658fc246937ff04ae72))
* Enhanced swipe-back and top button calibration in Liked Songs ([#537](https://github.com/oneulddu/Retrine/issues/537)) ([e8041d8](https://github.com/oneulddu/Retrine/commit/e8041d8f52ec3f4674c72cb2cb593e98212eb06c))
* Fixed tab bar preview positioning and Apple tab bar minimization behavior ([#532](https://github.com/oneulddu/Retrine/issues/532)) ([03a11f8](https://github.com/oneulddu/Retrine/commit/03a11f837dc78f6a7ec17860ecc2420b7616deee))
* Add translucent tab bar option when applying themes ([#492](https://github.com/oneulddu/Retrine/issues/492)) ([aaf7aba](https://github.com/oneulddu/Retrine/commit/aaf7abab53005f4eb2fea5ccad30ccf507eca282))
* Fixed an issue where the full-screen cover was obscured when activating a theme. ([#530](https://github.com/oneulddu/Retrine/issues/530)) ([1d3804d](https://github.com/oneulddu/Retrine/commit/1d3804d9affaca8be67db4f9fd405f08a0d3a7e3))
* Fixed missing BOOL return value in the hide popup hook ([#515](https://github.com/oneulddu/Retrine/issues/515)) ([2813bc1](https://github.com/oneulddu/Retrine/commit/2813bc1e6f63f52ed209cca15e521fa64da1c8ea))
* Added packaging bundle signature synchronization and an icon mismatch notice ([#501](https://github.com/oneulddu/Retrine/issues/501)) ([25f4b7f](https://github.com/oneulddu/Retrine/commit/25f4b7f10b7d4f5cddf9daefbae5ac891eb33417))
* Fixed an issue where the track menu did not open when tapped immediately after closing the page menu ([#517](https://github.com/oneulddu/Retrine/issues/517)) ([206a834](https://github.com/oneulddu/Retrine/commit/206a8343a3fab07022e6c3434ccfca94be0bcfba))
* Fixed search results disappearing when searching settings while navigating back ([07e6bd8](https://github.com/oneulddu/Retrine/commit/07e6bd8d57234c8c585d39ee44b05004d68acc86))
* Fixed player preview text blending into the background ([8a25b49](https://github.com/oneulddu/Retrine/commit/8a25b49b410e20664f0e72bfd6165dc2f0ce51fc))
* Made the bottom tab scrollbar transparent when displaying player skins ([#502](https://github.com/oneulddu/Retrine/issues/502)) ([42fa90c](https://github.com/oneulddu/Retrine/commit/42fa90cfcc8ea5c84f420fa714d7e5180f6d0bcf))
* Fixed player cover empty space and pause button sizing ([#512](https://github.com/oneulddu/Retrine/issues/512)) ([43762bc](https://github.com/oneulddu/Retrine/commit/43762bcc59701c133f6757a2d074f25b8bd93cef))
* Deferred batch geometry invalidation while scrolling the home feed ([#511](https://github.com/oneulddu/Retrine/issues/511)) ([061752f](https://github.com/oneulddu/Retrine/commit/061752fa44f2638e3b1fd7b3db5bd92a8083e30e))
* Support keeping launch animation until home and cover finish loading ([#489](https://github.com/oneulddu/Retrine/issues/489)) ([5d54b7a](https://github.com/oneulddu/Retrine/commit/5d54b7aab000cff698d287a44ffd59a278a973cc))
* Fixed an issue where the auto accent color fell back to the default color on white or neutral covers. ([#533](https://github.com/oneulddu/Retrine/issues/533)) ([b294028](https://github.com/oneulddu/Retrine/commit/b29402807644d40e3fdc88d055f9bb96bb079d9d))

### Performance

* Removed duplicate setItems and consolidated mini player layout callbacks on tab bar expansion ([#507](https://github.com/oneulddu/Retrine/issues/507)) ([438f4b0](https://github.com/oneulddu/Retrine/commit/438f4b0c1eb1f2c45537d6ec88da8f4e236a1681))
* Removed redundant layout and styling when transitioning to a minimized bottom tab bar ([#507](https://github.com/oneulddu/Retrine/issues/507)) ([ac63416](https://github.com/oneulddu/Retrine/commit/ac63416f4ca6f791420b481c9a4988976dbf85d4))

## [1.0.5-beta.9](https://github.com/oneulddu/Retrine/compare/v1.0.5-beta.8...v1.0.5-beta.9) (2026-12-30)


### Fixes

* DJ 곡 부족 시 메인 스레드 무한 반복 방지 ([bbc22f8](https://github.com/oneulddu/Retrine/commit/bbc22f87da36a9bb38163cb94baab55c4e438a6c))
* DJ 시트 복귀 후 미니 플레이어 배경이 사라지던 문제 수정 ([#481](https://github.com/oneulddu/Retrine/issues/481)) ([8f42b63](https://github.com/oneulddu/Retrine/commit/8f42b634b5aa34b2f266418c0f2a4eefcb666f19))
* iPad 화면 모양 설정 스트립 레이아웃 정렬 수정 ([#482](https://github.com/oneulddu/Retrine/issues/482)) ([e209eff](https://github.com/oneulddu/Retrine/commit/e209eff3e87639fea38c36646047d2c8c7864504))
* **native-player:** hide OnTour "Live events near you" scroll card ([#475](https://github.com/oneulddu/Retrine/issues/475)) ([d87b57b](https://github.com/oneulddu/Retrine/commit/d87b57becfab95eb954ef664e693c98fcfeed393))
* SGRPlayerOpenConnect Swift 제스처 대상 크래시 수정 ([#491](https://github.com/oneulddu/Retrine/issues/491)) ([2d543f7](https://github.com/oneulddu/Retrine/commit/2d543f731e0d447865fd7d05bd2b98186a8a0cf2))
* 가로 모드 큰 가사 활성화 시 재생·이전·다음 곡 컨트롤 표시 ([#490](https://github.com/oneulddu/Retrine/issues/490)) ([2943c8c](https://github.com/oneulddu/Retrine/commit/2943c8c086c04b508d353d1b928f49947c620bf7))
* 가로 플레이어 대기열·저장 시트에서 가로 모드 유지 ([#490](https://github.com/oneulddu/Retrine/issues/490)) ([3a85c7b](https://github.com/oneulddu/Retrine/commit/3a85c7b1ec6e8caefd608c356552b179c91fd6e9))
* 가로 플레이어 뒤 세로 AutoMix 커버 블렌딩 중단 ([#477](https://github.com/oneulddu/Retrine/issues/477)) ([ac5d7f0](https://github.com/oneulddu/Retrine/commit/ac5d7f0f913e162d39f8e48a1e85da943e2632cf))
* 가로 화면 아트워크 없음 시 세로 영상 준비 중단 ([#477](https://github.com/oneulddu/Retrine/issues/477)) ([946134e](https://github.com/oneulddu/Retrine/commit/946134ed1cbf6b94ab4d658ca799833597d663d2))
* 기본 화면 플레이어·재설계 대기열 앨범 커버 자르기 반영 ([#496](https://github.com/oneulddu/Retrine/issues/496)) ([a66a87c](https://github.com/oneulddu/Retrine/commit/a66a87c0a30156bb4b0b13e641d2b093b8a47295)), closes [#463](https://github.com/oneulddu/Retrine/issues/463)
* 꾸민 움직이는 앨범 표지의 레이어 누적 제거 ([2cffe3c](https://github.com/oneulddu/Retrine/commit/2cffe3c3f7475475f2d03e49813ad6efa41e297e))
* 리다이렉트되는 라디오 방송국 로고 표시 ([#473](https://github.com/oneulddu/Retrine/issues/473)) ([73d04ae](https://github.com/oneulddu/Retrine/commit/73d04aefeec59e0956f9cb0674de3baabaafb234))
* 릴리스 내 검색 결과에 다운로드·보관함 저장 배지 옵션 추가 ([#420](https://github.com/oneulddu/Retrine/issues/420)) ([1d94fb6](https://github.com/oneulddu/Retrine/commit/1d94fb6a962e72c7a9cda001b371af7c42fd6de8))
* 비주얼 모드 플레이어 커버·재생 아이콘과 미니 플레이어 대비 수정 ([#473](https://github.com/oneulddu/Retrine/issues/473)) ([cd00658](https://github.com/oneulddu/Retrine/commit/cd00658b865572c12c1f7be613c85e12997a6986))
* 비주얼 모드 플레이어 하단 띠·정사각형 커버·이동 버튼 수정 ([#473](https://github.com/oneulddu/Retrine/issues/473)) ([8ffff91](https://github.com/oneulddu/Retrine/commit/8ffff9114c3a4024f59f929632256822d38ce09e))
* 비주얼 모드에서 재생 버튼 원판이 처음에 빠지던 문제 수정 ([#473](https://github.com/oneulddu/Retrine/issues/473)) ([d9a6cab](https://github.com/oneulddu/Retrine/commit/d9a6cab6a81d8081a79833ff1fe35f64907c8c2b))
* 사이드바 길게 누르기 검은 박스 및 테마 글래스 비침 수정 ([#473](https://github.com/oneulddu/Retrine/issues/473)) ([3b82631](https://github.com/oneulddu/Retrine/commit/3b826317e0f140c350a3d4d6b5b06145242ece22))
* 설정 초기화 후 선택한 시작 애니메이션이 재생되지 않던 문제 수정 ([#493](https://github.com/oneulddu/Retrine/issues/493)) ([30d0430](https://github.com/oneulddu/Retrine/commit/30d0430e020284fcf0b750f49142a4d94b878d93))
* 설정 화면에서 검색 탭 복귀 시 키보드 자동 열기 복원 ([#473](https://github.com/oneulddu/Retrine/issues/473)) ([e79b608](https://github.com/oneulddu/Retrine/commit/e79b6084c7bd6035758069061d350f71c66876ac))
* 숨긴 컴필레이션 필터 선택 시 앱 멈춤 수정 ([#495](https://github.com/oneulddu/Retrine/issues/495)) ([3ba23b3](https://github.com/oneulddu/Retrine/commit/3ba23b34d9178f32e475a6a3390f92ba1d3f95fd))
* 숨은 재사용 셀에 가려진 미니 플레이어 곡 정보 수정 ([#480](https://github.com/oneulddu/Retrine/issues/480)) ([1b59226](https://github.com/oneulddu/Retrine/commit/1b592262fc2f6ed94c9207508cecc546800f97bb))
* 스크롤 중 플레이리스트가 맨 위로 돌아가던 문제 수정 ([#484](https://github.com/oneulddu/Retrine/issues/484)) ([9bc30d5](https://github.com/oneulddu/Retrine/commit/9bc30d5dcf6515ab7581204571afa24cdbe372a7))
* 시작 애니메이션 앞 Spotify 로고 화면 제거 ([#469](https://github.com/oneulddu/Retrine/issues/469)) ([92a7b02](https://github.com/oneulddu/Retrine/commit/92a7b0245b3a0fc460df1673298a9dd7f82aa42f))
* 아티스트 디스코그래피 드래그 핸들로 릴리스 순서 변경 지원 ([#467](https://github.com/oneulddu/Retrine/issues/467)) ([be76a99](https://github.com/oneulddu/Retrine/commit/be76a99312f4edad3a6d63df63f31d41b1887150))
* 아티스트 발매작 선택에서 플레이리스트·좋아요·재생목록 일괄 추가 지원 ([#423](https://github.com/oneulddu/Retrine/issues/423)) ([8acd6fa](https://github.com/oneulddu/Retrine/commit/8acd6fab5c53d15be4291922eece83047bb1a4a6))
* 아티스트 좋아요 행의 유리 카드가 사라지는 문제 수정 ([#447](https://github.com/oneulddu/Retrine/issues/447)) ([ca1a00f](https://github.com/oneulddu/Retrine/commit/ca1a00f9f0714ca3f20295cf97f0f91f4051ed65))
* 아티스트 프로필 뒤로가기 전환 전체에서 상단 검은 띠 숨김 보강 ([#474](https://github.com/oneulddu/Retrine/issues/474)) ([0388daf](https://github.com/oneulddu/Retrine/commit/0388daf197bba389c4088902415621e8cc7f433e))
* 아티스트 프로필 스와이프 뒤로가기 시 상단 검은 띠 숨김 ([#474](https://github.com/oneulddu/Retrine/issues/474)) ([97ea98e](https://github.com/oneulddu/Retrine/commit/97ea98e574fa001c9ab768f78643e44645d9a49a))
* 아티스트 프로필·앨범 커버 이미지 위치·확대/축소·자르기 지원 ([#463](https://github.com/oneulddu/Retrine/issues/463)) ([e5dfad2](https://github.com/oneulddu/Retrine/commit/e5dfad2a2206a38f219490d08cbd2405d8e058e3))
* 앨범 다운로드 배지 늘어짐과 첫 스크롤 끊김 개선 ([#476](https://github.com/oneulddu/Retrine/issues/476)) ([6628564](https://github.com/oneulddu/Retrine/commit/6628564402085ed3a7f3c9c51abd3dc5e6407cd1))
* 앨범 화면 3버튼 배치·2줄 설명·중립 재생 트랙 하이라이트 추가 ([#445](https://github.com/oneulddu/Retrine/issues/445)) ([e406c2f](https://github.com/oneulddu/Retrine/commit/e406c2f7e2b2844d524f928924e29719b8e8ee1c))
* 앱 시작 애니메이션의 간헐적 떨림 수정 ([#473](https://github.com/oneulddu/Retrine/issues/473)) ([cfaf84e](https://github.com/oneulddu/Retrine/commit/cfaf84ed107d05b2ece188dd7330f5761f5c0b64))
* 인앱 업데이트 설치 시 신뢰 프로필 단계 제거 ([c9b8397](https://github.com/oneulddu/Retrine/commit/c9b83977d29093b9ee4eb554dcdfc6148c0fa2b8))
* 장시간 백그라운드 후 WireGuard 프록시 복구 ([#487](https://github.com/oneulddu/Retrine/issues/487)) ([7272656](https://github.com/oneulddu/Retrine/commit/7272656fc3a2bf1695a2a25a8934f7d2839365f2))
* 재생 목록 전환 후 첫 곡 정보 표시 지연 수정 ([#482](https://github.com/oneulddu/Retrine/issues/482)) ([6f3677d](https://github.com/oneulddu/Retrine/commit/6f3677dd3ce2a7aae6f3c020553960fe8f09b5a4))
* 재설계 디스코그래피 진입 시 기존 화면 노출 방지 ([#476](https://github.com/oneulddu/Retrine/issues/476)) ([21c7a2b](https://github.com/oneulddu/Retrine/commit/21c7a2b2e1b18d40d57273c237169b8e3aeb9948))
* 재설계 보관함 플레이리스트 항목 기준 확대·축소 전환 지원 ([#439](https://github.com/oneulddu/Retrine/issues/439)) ([ad05112](https://github.com/oneulddu/Retrine/commit/ad051125f383c71194491f6ddd01a4159f4823c2))
* 재설계 보관함 화면에 앱 배경색이 적용되지 않던 문제 수정 ([#474](https://github.com/oneulddu/Retrine/issues/474)) ([a427ffa](https://github.com/oneulddu/Retrine/commit/a427ffab746637d136ea8b3f9d88893c373f0ecd))
* 재설계 아티스트 프로필 최근 앨범 중복 표시 수정 ([#476](https://github.com/oneulddu/Retrine/issues/476)) ([3e99e55](https://github.com/oneulddu/Retrine/commit/3e99e559ecbd788e37ae60957d5190c0aa343a7b))
* 재설계 플레이어 메뉴의 앨범·아티스트 이동 항목 편집 지원 ([#485](https://github.com/oneulddu/Retrine/issues/485)) ([6e41869](https://github.com/oneulddu/Retrine/commit/6e418693056e75bd1c485f60df543f2ab8d485d6))
* 재설계 홈 필터 첫 탭 복귀 및 팔로잉 선택 표시 수정 ([#494](https://github.com/oneulddu/Retrine/issues/494)) ([6567cd0](https://github.com/oneulddu/Retrine/commit/6567cd06bd6b5e6ae4438d30bc4cb02fd1125ea2))
* 저장 시트를 끌어올릴 때 떨림 수정 ([#447](https://github.com/oneulddu/Retrine/issues/447)) ([c53aef0](https://github.com/oneulddu/Retrine/commit/c53aef0326062a74681198bbf2f63b746e4870ca))
* 전체 디스코그래피 유형·연도 표시 및 컴필레이션 미리보기 보완 ([#486](https://github.com/oneulddu/Retrine/issues/486)) ([c87a761](https://github.com/oneulddu/Retrine/commit/c87a761d1cedfcde8316ba6bf25415d778f72343))
* 전체 화면 클립에서 커버 숨김 시 큰 가사 라인 미표시 수정 ([#472](https://github.com/oneulddu/Retrine/issues/472)) ([76c05c3](https://github.com/oneulddu/Retrine/commit/76c05c3df516cc86129ca77d44e6316d9063aee6))
* 접히는 플레이어 카드의 그림자가 유리 위에 그려지던 순서 수정 ([#439](https://github.com/oneulddu/Retrine/issues/439)) ([759c548](https://github.com/oneulddu/Retrine/commit/759c548bc549f24d846dc75c151083ff08b85b73))
* 플레이리스트 버튼 목록에서 사라진 정렬 복원 ([#447](https://github.com/oneulddu/Retrine/issues/447)) ([1a4f059](https://github.com/oneulddu/Retrine/commit/1a4f059941f585cf0c0b909674de48a3a5d4fece))
* 플레이어 열기·재진입 시 애니메이션 커버 즉시 표시 ([#479](https://github.com/oneulddu/Retrine/issues/479)) ([d478d0d](https://github.com/oneulddu/Retrine/commit/d478d0d364402032614d7230b44ff1eade76be96))
* 플레이어 하단 가사 소문자 내부 윤곽선 아티팩트 수정 ([#470](https://github.com/oneulddu/Retrine/issues/470)) ([99de68c](https://github.com/oneulddu/Retrine/commit/99de68cd700e448147b893712495785963f00e5a))
* 플레이어를 접을 때 색이 한꺼번에 사라지던 전환 수정 ([#439](https://github.com/oneulddu/Retrine/issues/439)) ([10e2400](https://github.com/oneulddu/Retrine/commit/10e24008e746188f998827eaea6039ef51cf7c0d))
* 한 줄 가사를 켜도 전체 화면 클립에서 빠지던 문제 수정 ([#478](https://github.com/oneulddu/Retrine/issues/478)) ([a49976c](https://github.com/oneulddu/Retrine/commit/a49976cb488940ece0f3f20e3c071d6e980496e8))
* 홈 필터 첫 탭 시 ValueChanged 직전 선택 덮어쓰기 방지 ([#494](https://github.com/oneulddu/Retrine/issues/494)) ([ee6580b](https://github.com/oneulddu/Retrine/commit/ee6580bdbbd85a8e399a5aa9687387d48c155c51))


### Performance

* DJ를 쓰지 않는 대기열의 불필요한 뷰 탐색 생략 ([f3b21b8](https://github.com/oneulddu/Retrine/commit/f3b21b82daa3715dc95803fda7dec87d2bfff54e))
* 가려진 플레이어의 렌더링과 타이머 중지 ([7ad1716](https://github.com/oneulddu/Retrine/commit/7ad1716ccc566826283f2b2c22133f9c5ce3b39c))
* 가사 처리 지연과 잠금화면 타이머 반복 제거 ([b9c3b76](https://github.com/oneulddu/Retrine/commit/b9c3b76633bd5f5984145e30275a30c9ea3c5430))
* 과열 시 노래방 모델 준비 중단과 일시정지 감시 정지 ([3ee74eb](https://github.com/oneulddu/Retrine/commit/3ee74eb337ddd8cc351b7852418a2b49c309da29))
* 셰이더 가사 중복 패스와 갤러리 원문 재처리 제거 ([ff080eb](https://github.com/oneulddu/Retrine/commit/ff080eb5d3970dde1581a353da947c0f18c47a91))
* 저장 시트를 끄는 동안의 중복 배치 제거 ([#447](https://github.com/oneulddu/Retrine/issues/447)) ([08afcfc](https://github.com/oneulddu/Retrine/commit/08afcfc1b6559eb67ef0e2263a81a08d0f7b141d))
* 화면 전반의 불필요한 재생·타이머·설정 조회 절감 ([080340a](https://github.com/oneulddu/Retrine/commit/080340a5bb600312569c07c02c40f0455c3acc99))

<!-- en -->
**English**

### Fixes

* Prevent main thread infinite loop when DJ tracks are insufficient ([bbc22f8](https://github.com/oneulddu/Retrine/commit/bbc22f87da36a9bb38163cb94baab55c4e438a6c))
* Fixed an issue where the mini player background disappeared after returning from the DJ sheet. ([#481](https://github.com/oneulddu/Retrine/issues/481)) ([8f42b63](https://github.com/oneulddu/Retrine/commit/8f42b634b5aa34b2f266418c0f2a4eefcb666f19))
* Fixed the layout alignment of the iPad appearance settings strip. ([#482](https://github.com/oneulddu/Retrine/issues/482)) ([e209eff](https://github.com/oneulddu/Retrine/commit/e209eff3e87639fea38c36646047d2c8c7864504))
* **native-player:** Hide OnTour "Live events near you" scroll card ([#475](https://github.com/oneulddu/Retrine/issues/475)) ([d87b57b](https://github.com/oneulddu/Retrine/commit/d87b57becfab95eb954ef664e693c98fcfeed393))
* Fixed SGRPlayerOpenConnect Swift gesture target crash ([#491](https://github.com/oneulddu/Retrine/issues/491)) ([2d543f7](https://github.com/oneulddu/Retrine/commit/2d543f731e0d447865fd7d05bd2b98186a8a0cf2))
* Show play, previous, and next track controls when large lyrics are enabled in landscape mode ([#490](https://github.com/oneulddu/Retrine/issues/490)) ([2943c8c](https://github.com/oneulddu/Retrine/commit/2943c8c086c04b508d353d1b928f49947c620bf7))
* Maintained landscape mode in landscape player queue and save sheet ([#490](https://github.com/oneulddu/Retrine/issues/490)) ([3a85c7b](https://github.com/oneulddu/Retrine/commit/3a85c7b1ec6e8caefd608c356552b179c91fd6e9))
* Stopped blending the vertical AutoMix cover behind the landscape player ([#477](https://github.com/oneulddu/Retrine/issues/477)) ([ac5d7f0](https://github.com/oneulddu/Retrine/commit/ac5d7f0f913e162d39f8e48a1e85da943e2632cf))
* Stop preparing vertical video when landscape artwork is missing ([#477](https://github.com/oneulddu/Retrine/issues/477)) ([946134e](https://github.com/oneulddu/Retrine/commit/946134ed1cbf6b94ab4d658ca799833597d663d2))
* Applied album cover cropping to the main player and redesigned queue ([#496](https://github.com/oneulddu/Retrine/issues/496)) ([a66a87c](https://github.com/oneulddu/Retrine/commit/a66a87c0a30156bb4b0b13e641d2b093b8a47295)), closes [#463](https://github.com/oneulddu/Retrine/issues/463)
* Removed layer accumulation on decorated animated album covers ([2cffe3c](https://github.com/oneulddu/Retrine/commit/2cffe3c3f7475475f2d03e49813ad6efa41e297e))
* Display logos for redirected radio stations ([#473](https://github.com/oneulddu/Retrine/issues/473)) ([73d04ae](https://github.com/oneulddu/Retrine/commit/73d04aefeec59e0956f9cb0674de3baabaafb234))
* Added options for download and library save badges in in-release search results. ([#420](https://github.com/oneulddu/Retrine/issues/420)) ([1d94fb6](https://github.com/oneulddu/Retrine/commit/1d94fb6a962e72c7a9cda001b371af7c42fd6de8))
* Adjusted contrast for the Visual Mode player cover, play icon, and mini-player ([#473](https://github.com/oneulddu/Retrine/issues/473)) ([cd00658](https://github.com/oneulddu/Retrine/commit/cd00658b865572c12c1f7be613c85e12997a6986))
* Adjusted the bottom bar, square cover, and navigation buttons in the Visual Mode player ([#473](https://github.com/oneulddu/Retrine/issues/473)) ([8ffff91](https://github.com/oneulddu/Retrine/commit/8ffff9114c3a4024f59f929632256822d38ce09e))
* Fixed an issue where the play button disc was initially missing in Visual Mode ([#473](https://github.com/oneulddu/Retrine/issues/473)) ([d9a6cab](https://github.com/oneulddu/Retrine/commit/d9a6cab6a81d8081a79833ff1fe35f64907c8c2b))
* Fixed the black box on sidebar long press and theme glass transparency issue ([#473](https://github.com/oneulddu/Retrine/issues/473)) ([3b82631](https://github.com/oneulddu/Retrine/commit/3b826317e0f140c350a3d4d6b5b06145242ece22))
* Fixed an issue where the selected startup animation did not play after resetting settings ([#493](https://github.com/oneulddu/Retrine/issues/493)) ([30d0430](https://github.com/oneulddu/Retrine/commit/30d0430e020284fcf0b750f49142a4d94b878d93))
* Restored automatic keyboard opening when returning to the Search tab from Settings ([#473](https://github.com/oneulddu/Retrine/issues/473)) ([e79b608](https://github.com/oneulddu/Retrine/commit/e79b6084c7bd6035758069061d350f71c66876ac))
* Fixed an issue where the app froze when selecting the hidden compilation filter. ([#495](https://github.com/oneulddu/Retrine/issues/495)) ([3ba23b3](https://github.com/oneulddu/Retrine/commit/3ba23b34d9178f32e475a6a3390f92ba1d3f95fd))
* Fixed mini player track info obscured by hidden reusable cells ([#480](https://github.com/oneulddu/Retrine/issues/480)) ([1b59226](https://github.com/oneulddu/Retrine/commit/1b592262fc2f6ed94c9207508cecc546800f97bb))
* Fixed an issue where the playlist scrolled back to the top while scrolling. ([#484](https://github.com/oneulddu/Retrine/issues/484)) ([9bc30d5](https://github.com/oneulddu/Retrine/commit/9bc30d5dcf6515ab7581204571afa24cdbe372a7))
* Removed Spotify logo screen before startup animation ([#469](https://github.com/oneulddu/Retrine/issues/469)) ([92a7b02](https://github.com/oneulddu/Retrine/commit/92a7b0245b3a0fc460df1673298a9dd7f82aa42f))
* Support reordering releases in the artist discography using drag handles ([#467](https://github.com/oneulddu/Retrine/issues/467)) ([be76a99](https://github.com/oneulddu/Retrine/commit/be76a99312f4edad3a6d63df63f31d41b1887150))
* Added support for bulk adding to playlists, likes, and the queue from artist release selections. ([#423](https://github.com/oneulddu/Retrine/issues/423)) ([8acd6fa](https://github.com/oneulddu/Retrine/commit/8acd6fab5c53d15be4291922eece83047bb1a4a6))
* Fixed an issue where the glass card in the artist like row disappeared. ([#447](https://github.com/oneulddu/Retrine/issues/447)) ([ca1a00f](https://github.com/oneulddu/Retrine/commit/ca1a00f9f0714ca3f20295cf97f0f91f4051ed65))
* Enhanced hiding of the top black bar across artist profile back transitions ([#474](https://github.com/oneulddu/Retrine/issues/474)) ([0388daf](https://github.com/oneulddu/Retrine/commit/0388daf197bba389c4088902415621e8cc7f433e))
* Hid the top black bar when swiping back on artist profiles ([#474](https://github.com/oneulddu/Retrine/issues/474)) ([97ea98e](https://github.com/oneulddu/Retrine/commit/97ea98e574fa001c9ab768f78643e44645d9a49a))
* Added support for positioning, zooming, and cropping artist profile and album cover images. ([#463](https://github.com/oneulddu/Retrine/issues/463)) ([e5dfad2](https://github.com/oneulddu/Retrine/commit/e5dfad2a2206a38f219490d08cbd2405d8e058e3))
* Resolved album download badge stretching and initial scroll stutter ([#476](https://github.com/oneulddu/Retrine/issues/476)) ([6628564](https://github.com/oneulddu/Retrine/commit/6628564402085ed3a7f3c9c51abd3dc5e6407cd1))
* Added 3-button layout, 2-line description, and neutral playback track highlight to the album screen ([#445](https://github.com/oneulddu/Retrine/issues/445)) ([e406c2f](https://github.com/oneulddu/Retrine/commit/e406c2f7e2b2844d524f928924e29719b8e8ee1c))
* Fixed intermittent stutter in the app launch animation. ([#473](https://github.com/oneulddu/Retrine/issues/473)) ([cfaf84e](https://github.com/oneulddu/Retrine/commit/cfaf84ed107d05b2ece188dd7330f5761f5c0b64))
* Removed the trust profile step when installing in-app updates ([c9b8397](https://github.com/oneulddu/Retrine/commit/c9b83977d29093b9ee4eb554dcdfc6148c0fa2b8))
* Restored WireGuard proxy after extended background time ([#487](https://github.com/oneulddu/Retrine/issues/487)) ([7272656](https://github.com/oneulddu/Retrine/commit/7272656fc3a2bf1695a2a25a8934f7d2839365f2))
* Fixed a delay in displaying the first track's info after switching playlists. ([#482](https://github.com/oneulddu/Retrine/issues/482)) ([6f3677d](https://github.com/oneulddu/Retrine/commit/6f3677dd3ce2a7aae6f3c020553960fe8f09b5a4))
* Prevented the previous screen from displaying when entering the redesigned discography. ([#476](https://github.com/oneulddu/Retrine/issues/476)) ([21c7a2b](https://github.com/oneulddu/Retrine/commit/21c7a2b2e1b18d40d57273c237169b8e3aeb9948))
* Added support for zooming in and out of playlist items in the redesigned Library ([#439](https://github.com/oneulddu/Retrine/issues/439)) ([ad05112](https://github.com/oneulddu/Retrine/commit/ad051125f383c71194491f6ddd01a4159f4823c2))
* Fixed an issue where the app background color was not applied to the redesigned library screen. ([#474](https://github.com/oneulddu/Retrine/issues/474)) ([a427ffa](https://github.com/oneulddu/Retrine/commit/a427ffab746637d136ea8b3f9d88893c373f0ecd))
* Fixed duplicate recent albums on the redesigned artist profile. ([#476](https://github.com/oneulddu/Retrine/issues/476)) ([3e99e55](https://github.com/oneulddu/Retrine/commit/3e99e559ecbd788e37ae60957d5190c0aa343a7b))
* Support editing album and artist navigation items in the redesigned player menu ([#485](https://github.com/oneulddu/Retrine/issues/485)) ([6e41869](https://github.com/oneulddu/Retrine/commit/6e418693056e75bd1c485f60df543f2ab8d485d6))
* Fixed returning to the first tab and 'Following' selection display in the redesigned Home filter ([#494](https://github.com/oneulddu/Retrine/issues/494)) ([6567cd0](https://github.com/oneulddu/Retrine/commit/6567cd06bd6b5e6ae4438d30bc4cb02fd1125ea2))
* Fixed jitter when pulling up the save sheet ([#447](https://github.com/oneulddu/Retrine/issues/447)) ([c53aef0](https://github.com/oneulddu/Retrine/commit/c53aef0326062a74681198bbf2f63b746e4870ca))
* Added type and year display to full discography and improved compilation previews ([#486](https://github.com/oneulddu/Retrine/issues/486)) ([c87a761](https://github.com/oneulddu/Retrine/commit/c87a761d1cedfcde8316ba6bf25415d778f72343))
* Fixed large lyrics line not displaying when hiding the cover in fullscreen clips ([#472](https://github.com/oneulddu/Retrine/issues/472)) ([76c05c3](https://github.com/oneulddu/Retrine/commit/76c05c3df516cc86129ca77d44e6316d9063aee6))
* Fixed rendering order where the folding player card's shadow was drawn over the glass ([#439](https://github.com/oneulddu/Retrine/issues/439)) ([759c548](https://github.com/oneulddu/Retrine/commit/759c548bc549f24d846dc75c151083ff08b85b73))
* Restored the missing sort option from the playlist button list ([#447](https://github.com/oneulddu/Retrine/issues/447)) ([1a4f059](https://github.com/oneulddu/Retrine/commit/1a4f059941f585cf0c0b909674de48a3a5d4fece))
* Immediately display animated covers when opening or re-entering the player ([#479](https://github.com/oneulddu/Retrine/issues/479)) ([d478d0d](https://github.com/oneulddu/Retrine/commit/d478d0d364402032614d7230b44ff1eade76be96))
* Fix inner outline artifacts on lowercase letters in bottom player lyrics ([#470](https://github.com/oneulddu/Retrine/issues/470)) ([99de68c](https://github.com/oneulddu/Retrine/commit/99de68cd700e448147b893712495785963f00e5a))
* Fixed a transition issue where colors disappeared all at once when collapsing the player ([#439](https://github.com/oneulddu/Retrine/issues/439)) ([10e2400](https://github.com/oneulddu/Retrine/commit/10e24008e746188f998827eaea6039ef51cf7c0d))
* Fixed an issue where single-line lyrics were missing in full-screen clips even when enabled ([#478](https://github.com/oneulddu/Retrine/issues/478)) ([a49976c](https://github.com/oneulddu/Retrine/commit/a49976cb488940ece0f3f20e3c071d6e980496e8))
* Prevented overwriting the previous selection right before ValueChanged on the first tap of the Home filter ([#494](https://github.com/oneulddu/Retrine/issues/494)) ([ee6580b](https://github.com/oneulddu/Retrine/commit/ee6580bdbbd85a8e399a5aa9687387d48c155c51))

### Performance

* Skip unnecessary view traversal for queues not using DJ ([f3b21b8](https://github.com/oneulddu/Retrine/commit/f3b21b82daa3715dc95803fda7dec87d2bfff54e))
* Stopped rendering and timers for hidden players ([7ad1716](https://github.com/oneulddu/Retrine/commit/7ad1716ccc566826283f2b2c22133f9c5ce3b39c))
* Eliminate lyric processing delays and recurring lock screen timers ([b9c3b76](https://github.com/oneulddu/Retrine/commit/b9c3b76633bd5f5984145e30275a30c9ea3c5430))
* Stop karaoke model preparation and pause monitoring on overheating ([3ee74eb](https://github.com/oneulddu/Retrine/commit/3ee74eb337ddd8cc351b7852418a2b49c309da29))
* Remove redundant shader lyric passes and gallery source text reprocessing ([ff080eb](https://github.com/oneulddu/Retrine/commit/ff080eb5d3970dde1581a353da947c0f18c47a91))
* Removed duplicate placement while dragging the save sheet ([#447](https://github.com/oneulddu/Retrine/issues/447)) ([08afcfc](https://github.com/oneulddu/Retrine/commit/08afcfc1b6559eb67ef0e2263a81a08d0f7b141d))
* Reduced unnecessary playback, timers, and settings lookups across screens ([080340a](https://github.com/oneulddu/Retrine/commit/080340a5bb600312569c07c02c40f0455c3acc99))

## [1.0.5-beta.8](https://github.com/oneulddu/Retrine/compare/v1.0.5-beta.7...v1.0.5-beta.8) (2026-12-29)


### Fixes

* About·Updater·WireGuard·AdBlock 결함 및 성능 개선 ([a50f534](https://github.com/oneulddu/Retrine/commit/a50f5347713a62c26822350b094e76daf2af3f6c))
* Album·Playlist·Artist 감사 버그 및 스크롤 성능 개선 ([62db830](https://github.com/oneulddu/Retrine/commit/62db830a033a61c355849e4fc5ca0aa57c59bfab))
* Apple 탭 바 간격 불균일 및 선택 강조색 미적용 수정 ([#436](https://github.com/oneulddu/Retrine/issues/436)) ([f5dbba4](https://github.com/oneulddu/Retrine/commit/f5dbba45041106e2ca6363164d2d2ee8ddc9eeb6))
* Apple 탭 바 축소 플래터 어두워짐 및 설정 검색 바 간격 보정 ([#436](https://github.com/oneulddu/Retrine/issues/436)) ([387aa81](https://github.com/oneulddu/Retrine/commit/387aa81c5ee76eed1d0bd8a19853b7f0ba8b9c16))
* Native UI 및 Live Activity 감사 결함·성능 수정 ([cbc29a7](https://github.com/oneulddu/Retrine/commit/cbc29a7685d0ff5d1dca42d94aa94f35e92d9910))
* Redesigned Kit 성능·누수·레이아웃 버그 수정 및 씬 상태 통합 ([13c06ba](https://github.com/oneulddu/Retrine/commit/13c06ba064035547e711f3eba0071020bd944a5e))
* Redesigned 테마·컨텍스트 메뉴·페이지 결함 및 성능·누수 수정 ([ccdb15b](https://github.com/oneulddu/Retrine/commit/ccdb15b5186a4565659196be5ac95b1bb37ad2d2))
* Stats·DJ·SponsorBlock·Party·LocalFiles·음악 인식 개선 ([c115929](https://github.com/oneulddu/Retrine/commit/c11592957872aa258253dcc212f3f15b4efb40e6))
* 가사·번역·파싱 결함 수정 및 성능 최적화 ([afe2338](https://github.com/oneulddu/Retrine/commit/afe2338fed45e584875524f2e1edaa2da4b95b59))
* 가져온 LRC 삭제 시 가사 로딩 표시기 복구 ([#437](https://github.com/oneulddu/Retrine/issues/437)) ([c4117bf](https://github.com/oneulddu/Retrine/commit/c4117bf67d824880fdb73981a7ff17843a47ec1c))
* 검색 탭 키보드 자동 열기 중복 설정 통합 및 이중 포커스 방지 ([#458](https://github.com/oneulddu/Retrine/issues/458)) ([17e5205](https://github.com/oneulddu/Retrine/commit/17e52051685a69533f18e48774ad8423dc8ac2e3))
* 검색 하위 페이지 복귀 직후 뒤로 갈 때 키보드 재활성화 방지 ([#458](https://github.com/oneulddu/Retrine/issues/458)) ([e639ab3](https://github.com/oneulddu/Retrine/commit/e639ab3de95075cf9549a45f29ec3c382a5a8410))
* 검색·라디오·커넥트·웹리모트·글꼴 결함 수정 및 최적화 ([6d2be1f](https://github.com/oneulddu/Retrine/commit/6d2be1f8876dc1356127e6def9df45e48d079eae))
* 대기열 닫는 중 첫 탭이 무시되던 문제 수정 ([#351](https://github.com/oneulddu/Retrine/issues/351)) ([e3c1a11](https://github.com/oneulddu/Retrine/commit/e3c1a11a75b7a1b9a0e5c56443d07457dadbe78a))
* 라이트 테마 재전환 시 UIButton 타이틀 라벨 재귀 크래시 수정 ([#432](https://github.com/oneulddu/Retrine/issues/432)) ([ded1956](https://github.com/oneulddu/Retrine/commit/ded19565fee532831200157e0ecaa1becdac71ae))
* 로컬 앨범 음표 아이콘 점멸과 참여 아티스트 누락 수정 ([#447](https://github.com/oneulddu/Retrine/issues/447)) ([498214a](https://github.com/oneulddu/Retrine/commit/498214aab652577e766fa9a757c49f03a7f168c3))
* 릴리스 스크롤·트랙 배지·액션 행·인기 트랙 접힘 보정 ([#447](https://github.com/oneulddu/Retrine/issues/447)) ([ce932af](https://github.com/oneulddu/Retrine/commit/ce932afc1b0ecd1bd40b4d086fcdec2530e0cec9))
* 미니 플레이어 곡 제목·아티스트 미표시 수정 ([#455](https://github.com/oneulddu/Retrine/issues/455)) ([0541cb0](https://github.com/oneulddu/Retrine/commit/0541cb00387e510a67e32c8c4f5ad1e0c41f1b0e))
* 미니 플레이어 진행선 캡슐 모서리 클리핑 보정 ([#447](https://github.com/oneulddu/Retrine/issues/447)) ([a40d2e8](https://github.com/oneulddu/Retrine/commit/a40d2e8d1a81bad94ba1931edfadd42a2769ea2f))
* 미니 플레이어 진행선 하단 틈·어긋남과 잘림 수정 ([#447](https://github.com/oneulddu/Retrine/issues/447)) ([6f2f3ae](https://github.com/oneulddu/Retrine/commit/6f2f3ae00aa0c14c89716d14b6653848ea9ca557))
* 번역 저장소 복구 메타데이터 검증·취소·진행 저장 O(N) 개선 및 모듈 분리 ([4b2093b](https://github.com/oneulddu/Retrine/commit/4b2093b895f1656b027f71cccf743a8dbdd9b677))
* 사용자 지정 시작 애니메이션 시 기본 스플래시 중복 억제 ([#435](https://github.com/oneulddu/Retrine/issues/435)) ([8dbb7c1](https://github.com/oneulddu/Retrine/commit/8dbb7c1bce421e7202b2a2e887fd60bf99dae219))
* 생성 모달 표시 중 검색 탭 전환 시 자동 키보드 포커스 복원 ([#461](https://github.com/oneulddu/Retrine/issues/461)) ([174c571](https://github.com/oneulddu/Retrine/commit/174c5712c827a6e6e336252c5be873003b7ab07f))
* 설정·온보딩·런치 애니메이션 버그·성능 개선 및 SGModPage 정리 ([e8303fb](https://github.com/oneulddu/Retrine/commit/e8303fb22df2edc7aa79f4fbfc7e88dda0e44a93))
* 셰이더·모션·잠금화면·PiP·라이브 액티비티 결함 수정 및 최적화 ([0a803fa](https://github.com/oneulddu/Retrine/commit/0a803fa2c6770e8a1dfaf9746d70a26c0cf1cb60))
* 아이패드 패널 축소 커버 시 기본 가사 미리보기 중복 억제 ([#441](https://github.com/oneulddu/Retrine/issues/441)) ([418c2aa](https://github.com/oneulddu/Retrine/commit/418c2aacd60d251cee603240b4b04f0b8fc929bd))
* 아티스트 좋아요 행·커스텀 사진·디스코그래피 표시 수정 ([#447](https://github.com/oneulddu/Retrine/issues/447)) ([d5e2097](https://github.com/oneulddu/Retrine/commit/d5e20974bf66256a08aaa9619645cbda57cbf91c))
* 앨범 내 검색에서 화면 밖 곡의 More options 메뉴 항상 표시 ([61fc5ee](https://github.com/oneulddu/Retrine/commit/61fc5ee90d04363ef2a904c6c08c60df674155c7))
* 앨범 트랙 더보기 메뉴 선택 외곽선 행 전체 감쌈 수정 ([#466](https://github.com/oneulddu/Retrine/issues/466)) ([0121689](https://github.com/oneulddu/Retrine/commit/0121689c868224c105d70261b6e915608c408dc1))
* 앨범 트랙 행 다운로드·좋아요 아이콘 정렬과 간격 통일 ([#462](https://github.com/oneulddu/Retrine/issues/462)) ([2333031](https://github.com/oneulddu/Retrine/commit/2333031cfc7ffc37195cfa26c508e572f6d451f2))
* 앱 실행 직후 미니 플레이어 진행 막대 크기·위치 어긋남 보정 ([#443](https://github.com/oneulddu/Retrine/issues/443)) ([2cc9ac5](https://github.com/oneulddu/Retrine/commit/2cc9ac5de041b956daa681ba9038e61ffaf8fd24))
* 오디오·Sing·Haptics·Lossless·모델 다운로드 결함 수정 및 최적화 ([85beeb3](https://github.com/oneulddu/Retrine/commit/85beeb32455f1c5eb34dc75c078cdc7e0f8242ea))
* 음악 인식 뒤 잠금 화면 제어가 끊기던 문제 수정 ([#455](https://github.com/oneulddu/Retrine/issues/455)) ([7639d69](https://github.com/oneulddu/Retrine/commit/7639d696405ee1cc4b25383a9f9cb4b19acb4fe4))
* 재생 중인 곡이 없을 때 탭 바 축소 억제 및 검색창 위치 보정 ([#450](https://github.com/oneulddu/Retrine/issues/450)) ([4d9a378](https://github.com/oneulddu/Retrine/commit/4d9a3789993a25d1a0b88c76b06c3e04169cb25c))
* 저장 시트 뒤로가기 중 상단 버튼 겹침 수정 ([#425](https://github.com/oneulddu/Retrine/issues/425)) ([6611cf2](https://github.com/oneulddu/Retrine/commit/6611cf297e8c53f452dc5410ba23d17d8783356c))
* 저장 시트 복귀 후 겹침·버튼 잘림 수정 ([#425](https://github.com/oneulddu/Retrine/issues/425), [#442](https://github.com/oneulddu/Retrine/issues/442)) ([5bc9776](https://github.com/oneulddu/Retrine/commit/5bc97761b2f66c64e6ef57cc46c259bd8d3553c6))
* 저장 시트 새 플레이리스트 잘림·관리 배경 수정 ([#425](https://github.com/oneulddu/Retrine/issues/425), [#442](https://github.com/oneulddu/Retrine/issues/442)) ([605c4b6](https://github.com/oneulddu/Retrine/commit/605c4b60d04b059eb695a678b9ad09ceab931811))
* 저장 시트 전환 중 비치던 Spotify 원본 버튼 가림 ([#425](https://github.com/oneulddu/Retrine/issues/425)) ([d089c4c](https://github.com/oneulddu/Retrine/commit/d089c4c8749315bce7320f4c2ecf6dd7d7a7d5e2))
* 저장 시트 프리징·공백·관리 화면 겹침 수정 ([#425](https://github.com/oneulddu/Retrine/issues/425), [#440](https://github.com/oneulddu/Retrine/issues/440), [#442](https://github.com/oneulddu/Retrine/issues/442)) ([40047c3](https://github.com/oneulddu/Retrine/commit/40047c37d0f0d22e02d445ac5b4d52eb8239beb7))
* 저전력·발열 시 가사 스크롤 애니메이션 유지 및 발열 기준 상향 ([29f59fe](https://github.com/oneulddu/Retrine/commit/29f59fe220be73d8a0fefac6a76e32a66e72f0d0))
* 집중 모드 아티스트 사진 잘림과 DJ 카드 배경 가림 수정 ([#453](https://github.com/oneulddu/Retrine/issues/453)) ([e520393](https://github.com/oneulddu/Retrine/commit/e520393e16865c13805e9a7828352e23917d6dc5))
* 집중 모드 홈 카드 분리 서브트리 재부착 시 갱신 누락 수정 ([#434](https://github.com/oneulddu/Retrine/issues/434)) ([1b0d95f](https://github.com/oneulddu/Retrine/commit/1b0d95f4b3cd74aad1de8b65e276a653b861bc33))
* 첫 라이트 테마 전환 시 프로필 드로어 라벨 흰색 잔존 수정 ([#432](https://github.com/oneulddu/Retrine/issues/432)) ([ee24c6a](https://github.com/oneulddu/Retrine/commit/ee24c6a5ac3339df193bc99af7a413b1b29e1437))
* 플레이어·미니바·큐·셰이더 결함 수정 및 성능·메모리 최적화 ([023aaf6](https://github.com/oneulddu/Retrine/commit/023aaf62b169b18ac284fb0b59c03da6d0094bc2))
* 플레이어를 닫은 뒤 긴 화면 스크롤이 튀던 문제 수정 ([#460](https://github.com/oneulddu/Retrine/issues/460)) ([56dbdd0](https://github.com/oneulddu/Retrine/commit/56dbdd001f09f7b948521e03dd37ea637b697864))
* 홈 스크롤 시 섹션 높이 반복 재계산으로 화면이 튀는 문제 수정 ([#447](https://github.com/oneulddu/Retrine/issues/447)) ([9b98a02](https://github.com/oneulddu/Retrine/commit/9b98a02e9d951ce4825d8498fee9baecb5bdf11b))
* 홈 음악 탭 고정 선반 여백과 삭제 섹션 간격 보정 ([#448](https://github.com/oneulddu/Retrine/issues/448)) ([84483cd](https://github.com/oneulddu/Retrine/commit/84483cd5c3ac889349b34f860babc3aa79a2d20c))
* 홈 탭 복귀 후 상단 헤더 스크롤 추적 복구 ([#449](https://github.com/oneulddu/Retrine/issues/449)) ([50210a0](https://github.com/oneulddu/Retrine/commit/50210a05dd53a249921a455e8578fc00f7e35032))
* 홈 피드 갱신 후 추천 항목 상단 그라데이션 복구 ([#452](https://github.com/oneulddu/Retrine/issues/452)) ([bc48627](https://github.com/oneulddu/Retrine/commit/bc4862746289b0ea4c37b90803f8e8e7f143f839))
* 홈 피드가 다시 적용돼도 추천 선반 순서 유지 ([#460](https://github.com/oneulddu/Retrine/issues/460)) ([07671c4](https://github.com/oneulddu/Retrine/commit/07671c4e928f3830f8dfac1251eed1f9450e9c79))
* 홈·라이브러리·내비바·페이지줌 성능 최적화 및 오류 수정 ([ef4bd1d](https://github.com/oneulddu/Retrine/commit/ef4bd1df90ef36284c5d9390beb89c338ebab76c))
* 흐르는 배경 일시정지·복귀 시 색상 유지 및 깜빡임 수정 ([#459](https://github.com/oneulddu/Retrine/issues/459)) ([aae657b](https://github.com/oneulddu/Retrine/commit/aae657bbee04463309fc731e6e2afa607ed75d41))

<!-- en -->
**English**

### Fixes

* Bug fixes and performance improvements for About, Updater, WireGuard, and AdBlock ([a50f534](https://github.com/oneulddu/Retrine/commit/a50f5347713a62c26822350b094e76daf2af3f6c))
* Fixed Album·Playlist·Artist audit bugs and improved scrolling performance. ([62db830](https://github.com/oneulddu/Retrine/commit/62db830a033a61c355849e4fc5ca0aa57c59bfab))
* Fixed uneven Apple tab bar spacing and missing selection highlight color ([#436](https://github.com/oneulddu/Retrine/issues/436)) ([f5dbba4](https://github.com/oneulddu/Retrine/commit/f5dbba45041106e2ca6363164d2d2ee8ddc9eeb6))
* Fixed Apple tab bar collapsed platter darkening and adjusted Settings search bar spacing ([#436](https://github.com/oneulddu/Retrine/issues/436)) ([387aa81](https://github.com/oneulddu/Retrine/commit/387aa81c5ee76eed1d0bd8a19853b7f0ba8b9c16))
* Fixed Native UI and Live Activity audit defects and performance issues. ([cbc29a7](https://github.com/oneulddu/Retrine/commit/cbc29a7685d0ff5d1dca42d94aa94f35e92d9910))
* Fixed Redesigned Kit performance, leak, and layout bugs, and consolidated scene states ([13c06ba](https://github.com/oneulddu/Retrine/commit/13c06ba064035547e711f3eba0071020bd944a5e))
* Fixed bugs, performance, and leaks in the Redesigned theme, context menu, and pages. ([ccdb15b](https://github.com/oneulddu/Retrine/commit/ccdb15b5186a4565659196be5ac95b1bb37ad2d2))
* Stats, DJ, SponsorBlock, Party, LocalFiles, and music recognition improvements ([c115929](https://github.com/oneulddu/Retrine/commit/c11592957872aa258253dcc212f3f15b4efb40e6))
* Fixed lyrics, translation, and parsing bugs, and optimized performance ([afe2338](https://github.com/oneulddu/Retrine/commit/afe2338fed45e584875524f2e1edaa2da4b95b59))
* Restored lyrics loading indicator when deleting imported LRC files ([#437](https://github.com/oneulddu/Retrine/issues/437)) ([c4117bf](https://github.com/oneulddu/Retrine/commit/c4117bf67d824880fdb73981a7ff17843a47ec1c))
* Consolidated duplicate auto-open keyboard settings in the search tab and prevented double focus ([#458](https://github.com/oneulddu/Retrine/issues/458)) ([17e5205](https://github.com/oneulddu/Retrine/commit/17e52051685a69533f18e48774ad8423dc8ac2e3))
* Prevented keyboard reactivation when navigating back immediately after returning to a search subpage ([#458](https://github.com/oneulddu/Retrine/issues/458)) ([e639ab3](https://github.com/oneulddu/Retrine/commit/e639ab3de95075cf9549a45f29ec3c382a5a8410))
* Bug fixes and optimizations for Search, Radio, Connect, Web Remote, and fonts ([6d2be1f](https://github.com/oneulddu/Retrine/commit/6d2be1f8876dc1356127e6def9df45e48d079eae))
* Fixed an issue where the first tap was ignored while closing the queue ([#351](https://github.com/oneulddu/Retrine/issues/351)) ([e3c1a11](https://github.com/oneulddu/Retrine/commit/e3c1a11a75b7a1b9a0e5c56443d07457dadbe78a))
* Fixed a recursive crash with UIButton title labels when switching back to Light theme ([#432](https://github.com/oneulddu/Retrine/issues/432)) ([ded1956](https://github.com/oneulddu/Retrine/commit/ded19565fee532831200157e0ecaa1becdac71ae))
* Fixed music note icon flickering and missing contributing artists in local albums. ([#447](https://github.com/oneulddu/Retrine/issues/447)) ([498214a](https://github.com/oneulddu/Retrine/commit/498214aab652577e766fa9a757c49f03a7f168c3))
* Adjusted release scrolling, track badges, action row, and popular track collapse ([#447](https://github.com/oneulddu/Retrine/issues/447)) ([ce932af](https://github.com/oneulddu/Retrine/commit/ce932afc1b0ecd1bd40b4d086fcdec2530e0cec9))
* Fixed song title and artist not displaying in the mini player ([#455](https://github.com/oneulddu/Retrine/issues/455)) ([0541cb0](https://github.com/oneulddu/Retrine/commit/0541cb00387e510a67e32c8c4f5ad1e0c41f1b0e))
* Fixed capsule corner clipping on the mini-player progress bar. ([#447](https://github.com/oneulddu/Retrine/issues/447)) ([a40d2e8](https://github.com/oneulddu/Retrine/commit/a40d2e8d1a81bad94ba1931edfadd42a2769ea2f))
* Fixed bottom gap, misalignment, and clipping of the mini-player progress bar ([#447](https://github.com/oneulddu/Retrine/issues/447)) ([6f2f3ae](https://github.com/oneulddu/Retrine/commit/6f2f3ae00aa0c14c89716d14b6653848ea9ca557))
* Optimized translation storage recovery metadata validation, cancellation, and progress saving to O(N), and separated modules ([4b2093b](https://github.com/oneulddu/Retrine/commit/4b2093b895f1656b027f71cccf743a8dbdd9b677))
* Suppress duplicate default splash screen during custom startup animation ([#435](https://github.com/oneulddu/Retrine/issues/435)) ([8dbb7c1](https://github.com/oneulddu/Retrine/commit/8dbb7c1bce421e7202b2a2e887fd60bf99dae219))
* Automatically restore keyboard focus when switching to the search tab while the creation modal is open ([#461](https://github.com/oneulddu/Retrine/issues/461)) ([174c571](https://github.com/oneulddu/Retrine/commit/174c5712c827a6e6e336252c5be873003b7ab07f))
* Fixed bugs and improved performance for settings, onboarding, and launch animations, and cleaned up SGModPage ([e8303fb](https://github.com/oneulddu/Retrine/commit/e8303fb22df2edc7aa79f4fbfc7e88dda0e44a93))
* Bug fixes and optimizations for shaders, motion, Lock Screen, PiP, and Live Activities ([0a803fa](https://github.com/oneulddu/Retrine/commit/0a803fa2c6770e8a1dfaf9746d70a26c0cf1cb60))
* Suppressed duplicate default lyrics preview when collapsing the iPad panel ([#441](https://github.com/oneulddu/Retrine/issues/441)) ([418c2aa](https://github.com/oneulddu/Retrine/commit/418c2aacd60d251cee603240b4b04f0b8fc929bd))
* Fixed display of artist like row, custom photo, and discography. ([#447](https://github.com/oneulddu/Retrine/issues/447)) ([d5e2097](https://github.com/oneulddu/Retrine/commit/d5e20974bf66256a08aaa9619645cbda57cbf91c))
* Always display the More options menu for off-screen tracks in album search ([61fc5ee](https://github.com/oneulddu/Retrine/commit/61fc5ee90d04363ef2a904c6c08c60df674155c7))
* Fixed the selection outline wrapping the entire row in the album track more menu. ([#466](https://github.com/oneulddu/Retrine/issues/466)) ([0121689](https://github.com/oneulddu/Retrine/commit/0121689c868224c105d70261b6e915608c408dc1))
* Standardized the alignment and spacing of download and like icons in album track rows ([#462](https://github.com/oneulddu/Retrine/issues/462)) ([2333031](https://github.com/oneulddu/Retrine/commit/2333031cfc7ffc37195cfa26c508e572f6d451f2))
* Fixed mini-player progress bar size and position misalignment immediately after app launch ([#443](https://github.com/oneulddu/Retrine/issues/443)) ([2cc9ac5](https://github.com/oneulddu/Retrine/commit/2cc9ac5de041b956daa681ba9038e61ffaf8fd24))
* Bug fixes and optimizations for Audio, Sing, Haptics, Lossless, and model download ([85beeb3](https://github.com/oneulddu/Retrine/commit/85beeb32455f1c5eb34dc75c078cdc7e0f8242ea))
* Fixed an issue where lock screen controls disconnected after music recognition. ([#455](https://github.com/oneulddu/Retrine/issues/455)) ([7639d69](https://github.com/oneulddu/Retrine/commit/7639d696405ee1cc4b25383a9f9cb4b19acb4fe4))
* Prevent tab bar collapse and adjust search bar position when no track is playing ([#450](https://github.com/oneulddu/Retrine/issues/450)) ([4d9a378](https://github.com/oneulddu/Retrine/commit/4d9a3789993a25d1a0b88c76b06c3e04169cb25c))
* Fixed overlapping top buttons when navigating back from the save sheet ([#425](https://github.com/oneulddu/Retrine/issues/425)) ([6611cf2](https://github.com/oneulddu/Retrine/commit/6611cf297e8c53f452dc5410ba23d17d8783356c))
* Fixed overlapping and button clipping after returning to the save sheet ([#425](https://github.com/oneulddu/Retrine/issues/425), [#442](https://github.com/oneulddu/Retrine/issues/442)) ([5bc9776](https://github.com/oneulddu/Retrine/commit/5bc97761b2f66c64e6ef57cc46c259bd8d3553c6))
* Fixed new playlist clipping and management background in the save sheet ([#425](https://github.com/oneulddu/Retrine/issues/425), [#442](https://github.com/oneulddu/Retrine/issues/442)) ([605c4b6](https://github.com/oneulddu/Retrine/commit/605c4b60d04b059eb695a678b9ad09ceab931811))
* Hid the original Spotify button visible during save sheet transitions ([#425](https://github.com/oneulddu/Retrine/issues/425)) ([d089c4c](https://github.com/oneulddu/Retrine/commit/d089c4c8749315bce7320f4c2ecf6dd7d7a7d5e2))
* Fixed freezing, blank spaces, and management screen overlapping in the save sheet ([#425](https://github.com/oneulddu/Retrine/issues/425), [#440](https://github.com/oneulddu/Retrine/issues/440), [#442](https://github.com/oneulddu/Retrine/issues/442)) ([40047c3](https://github.com/oneulddu/Retrine/commit/40047c37d0f0d22e02d445ac5b4d52eb8239beb7))
* Maintain lyric scroll animation during low power and overheating, and raise the thermal threshold ([29f59fe](https://github.com/oneulddu/Retrine/commit/29f59fe220be73d8a0fefac6a76e32a66e72f0d0))
* Fixed artist photo clipping and obscured DJ card background in Focus Mode ([#453](https://github.com/oneulddu/Retrine/issues/453)) ([e520393](https://github.com/oneulddu/Retrine/commit/e520393e16865c13805e9a7828352e23917d6dc5))
* Fixed missing update when reattaching detached subtree in Focus Mode home card ([#434](https://github.com/oneulddu/Retrine/issues/434)) ([1b0d95f](https://github.com/oneulddu/Retrine/commit/1b0d95f4b3cd74aad1de8b65e276a653b861bc33))
* Fixed profile drawer labels remaining white upon the initial switch to Light theme ([#432](https://github.com/oneulddu/Retrine/issues/432)) ([ee24c6a](https://github.com/oneulddu/Retrine/commit/ee24c6a5ac3339df193bc99af7a413b1b29e1437))
* Fixed player, minibar, queue, and shader bugs, and optimized performance and memory. ([023aaf6](https://github.com/oneulddu/Retrine/commit/023aaf62b169b18ac284fb0b59c03da6d0094bc2))
* Fixed an issue where the scroll jumped on long screens after closing the player ([#460](https://github.com/oneulddu/Retrine/issues/460)) ([56dbdd0](https://github.com/oneulddu/Retrine/commit/56dbdd001f09f7b948521e03dd37ea637b697864))
* Fixed an issue where the screen jumped due to repeated section height recalculations when scrolling the Home screen. ([#447](https://github.com/oneulddu/Retrine/issues/447)) ([9b98a02](https://github.com/oneulddu/Retrine/commit/9b98a02e9d951ce4825d8498fee9baecb5bdf11b))
* Adjusted pinned shelf margins and deleted section spacing in the Home Music tab. ([#448](https://github.com/oneulddu/Retrine/issues/448)) ([84483cd](https://github.com/oneulddu/Retrine/commit/84483cd5c3ac889349b34f860babc3aa79a2d20c))
* Restored top header scroll tracking after returning to the Home tab ([#449](https://github.com/oneulddu/Retrine/issues/449)) ([50210a0](https://github.com/oneulddu/Retrine/commit/50210a05dd53a249921a455e8578fc00f7e35032))
* Restored the top gradient of recommended items after refreshing the home feed. ([#452](https://github.com/oneulddu/Retrine/issues/452)) ([bc48627](https://github.com/oneulddu/Retrine/commit/bc4862746289b0ea4c37b90803f8e8e7f143f839))
* Maintained recommendation shelf order even when the Home feed is reapplied ([#460](https://github.com/oneulddu/Retrine/issues/460)) ([07671c4](https://github.com/oneulddu/Retrine/commit/07671c4e928f3830f8dfac1251eed1f9450e9c79))
* Performance optimizations and bug fixes for Home, Library, navigation bar, and page zoom. ([ef4bd1d](https://github.com/oneulddu/Retrine/commit/ef4bd1df90ef36284c5d9390beb89c338ebab76c))
* Fixed flickering and preserved colors when pausing and resuming scrolling backgrounds. ([#459](https://github.com/oneulddu/Retrine/issues/459)) ([aae657b](https://github.com/oneulddu/Retrine/commit/aae657bbee04463309fc731e6e2afa607ed75d41))

## [1.0.5-beta.7](https://github.com/oneulddu/Retrine/compare/v1.0.5-beta.6...v1.0.5-beta.7) (2026-12-28)


### Fixes

* 3분할 ±10초 탐색 제스처 미작동 및 플레이어 제목 행 사라짐 수정 ([#415](https://github.com/oneulddu/Retrine/issues/415)) ([a8caee2](https://github.com/oneulddu/Retrine/commit/a8caee27f32dfe1530a1c9bdf549387a0085e1cf))
* Apple 스타일 대기열 스와이프 오선택 방지 및 편집 상태 동기화 ([#427](https://github.com/oneulddu/Retrine/issues/427)) ([37faae1](https://github.com/oneulddu/Retrine/commit/37faae129511c3343d0eea04045b8dcb536a07ff)), closes [#411](https://github.com/oneulddu/Retrine/issues/411)
* Apple 스타일 대기열 행 스와이프 추가·제거 제스처 추가 ([#411](https://github.com/oneulddu/Retrine/issues/411)) ([7186c4d](https://github.com/oneulddu/Retrine/commit/7186c4d72ed8755084ac30a985ee66b80c0f9f97))
* check-platform 백업 키 분류 및 오류 로그 위반 수정 ([ccb3abd](https://github.com/oneulddu/Retrine/commit/ccb3abd65d6fcd1b0caca98255db6aa29fc79dbd))
* iPad 분할 드래그 간섭과 일반 플리 초기 스크롤 수정 ([#417](https://github.com/oneulddu/Retrine/issues/417)) ([d583902](https://github.com/oneulddu/Retrine/commit/d583902d1d3584fa2500afd8a037738c710c78f0))
* iPad 분할 드래그 시 트랙 밀림 및 가로 상단 칩 잘림 수정 ([#417](https://github.com/oneulddu/Retrine/issues/417)) ([91ffa30](https://github.com/oneulddu/Retrine/commit/91ffa3036f0e4c25c04c89caf653bbf7b21a2480))
* iPad 좋아요 아트워크 잔존·가로 정렬·진입 스크롤 수정 ([#417](https://github.com/oneulddu/Retrine/issues/417)) ([2d6207a](https://github.com/oneulddu/Retrine/commit/2d6207ad988b1e9508c3f0d3a7d64574c7ee087d))
* Saved in 시트 iOS 26+ 리퀴드 글래스·상단 원형 버튼 적용 ([#365](https://github.com/oneulddu/Retrine/issues/365)) ([6fe3019](https://github.com/oneulddu/Retrine/commit/6fe30191079f8f00d8d5451f074c9bd860186310))
* Saved in 플레이리스트 저장 시트 Apple Music 스타일 개선 ([#365](https://github.com/oneulddu/Retrine/issues/365)) ([dfc0442](https://github.com/oneulddu/Retrine/commit/dfc0442239c065e9b7f28704b635a9873d650e92))
* Sing 곡별 스템 캐시·자동 접기 필·플레이어 믹서 및 Stage 패널 추가 ([461f9fa](https://github.com/oneulddu/Retrine/commit/461f9fa1fc57f348a0df62033a35759855f3ac3a))
* Spotify 9.2.10 아티스트 좋아요 피처링 곡 누락 복구 ([#416](https://github.com/oneulddu/Retrine/issues/416)) ([65088fb](https://github.com/oneulddu/Retrine/commit/65088fb2e58154b54612564388c65a2eeaf89b56))
* Spotify 9.2.10 호스트 계약·무음 폴백 5건 수정 ([9437b3a](https://github.com/oneulddu/Retrine/commit/9437b3a880b83a4bfef71f8027c3d05c35672bb4))
* 가로 모드 플레이어 닫기 버튼에 숨김 설정 적용 ([#413](https://github.com/oneulddu/Retrine/issues/413)) ([9afbc82](https://github.com/oneulddu/Retrine/commit/9afbc82cf5418a41f8cf9ced516f756d812191e2))
* 가사 매칭·Retrine DJ 고도화 및 번체 중국어 추가 ([d5bf8d4](https://github.com/oneulddu/Retrine/commit/d5bf8d42366e605fd55c07bda47f9341e19b0196))
* 가사 화면 독립 배경 설정 추가 ([#405](https://github.com/oneulddu/Retrine/issues/405)) ([a87f675](https://github.com/oneulddu/Retrine/commit/a87f6756fb898fe64308be1e97db166ef2f183fa))
* 곡별·장르별 오디오 DSP 프리셋 자동 전환 추가 ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([51eb0e2](https://github.com/oneulddu/Retrine/commit/51eb0e22e867f6249bc95e4b71050f8c4c037802))
* 공간 악기 믹서 단독 솔로·뮤트·레벨 연동 및 무대 배치 프리셋 추가 ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([cc3fc17](https://github.com/oneulddu/Retrine/commit/cc3fc1707996e1c47a4cef36589485f96f375bc8))
* 긴 제목·아티스트 마키 스크롤 방식 선택 옵션 추가 ([#403](https://github.com/oneulddu/Retrine/issues/403)) ([9a5e1d3](https://github.com/oneulddu/Retrine/commit/9a5e1d3229a62d59270d018c0ca17877f6f08ddf))
* 독일어(Deutsch) UI·설정·확장 번역 추가 ([#207](https://github.com/oneulddu/Retrine/issues/207)) ([da727c6](https://github.com/oneulddu/Retrine/commit/da727c6f8c10b464d2114e82fc8ea035396c4602))
* 드로어 선행 아이콘 CALayer 비트맵 즉시 리컬러링 및 지연 레이아웃 보강 ([#429](https://github.com/oneulddu/Retrine/issues/429)) ([a4a9477](https://github.com/oneulddu/Retrine/commit/a4a947739358bedcfddc752ce1ee4ded560a1fd0))
* 듣기 통계 상위 아티스트 셀 훅 대상 보정 ([#382](https://github.com/oneulddu/Retrine/issues/382)) ([f0b1798](https://github.com/oneulddu/Retrine/commit/f0b179873f0975b9db73ed11a625318eb9fead46))
* 라이트 테마 프로필 메뉴 선행 아이콘 대비 및 활동 캐러셀 배경 수정 ([#429](https://github.com/oneulddu/Retrine/issues/429)) ([6a70ecb](https://github.com/oneulddu/Retrine/commit/6a70ecb33d03484a3469e74b76328deaffe21c9e))
* 로컬 네트워크 웹 리모컨 및 실시간 가사 뷰어 추가 ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([6026086](https://github.com/oneulddu/Retrine/commit/602608650b8eb963070acdb9fa45bd534f3d37e7))
* 리디자인 전체 플레이어 진행 막대 커스텀 레일 장착 복구 ([#428](https://github.com/oneulddu/Retrine/issues/428)) ([f0c95c6](https://github.com/oneulddu/Retrine/commit/f0c95c6057be904b8c3390638b56fb9ba5113ce9))
* 리디자인 플레이리스트 로딩 행 반투명·테마 대응 채우기 적용 ([#419](https://github.com/oneulddu/Retrine/issues/419)) ([cc2396b](https://github.com/oneulddu/Retrine/commit/cc2396b23b68f98851097a4cf997133740b5b023))
* 릴리즈 팝업 텍스트 겹침 및 헤더 스크롤 상단 깜빡임 수정 ([#410](https://github.com/oneulddu/Retrine/issues/410)) ([c2cabf4](https://github.com/oneulddu/Retrine/commit/c2cabf4622a74ace188e160e47622128187c7083))
* 미니플레이어 곡 전환 시 앨범 커버 원형 즉시 유지 ([#417](https://github.com/oneulddu/Retrine/issues/417)) ([8536f90](https://github.com/oneulddu/Retrine/commit/8536f909d775d4b7adcda9243f26057b6fe1f214))
* 미니플레이어 곡 전환 커버·이전 버튼 및 실행 직후 좋아요 버튼 수정 ([#417](https://github.com/oneulddu/Retrine/issues/417)) ([b548ae0](https://github.com/oneulddu/Retrine/commit/b548ae0dae24e1f3e24f6f74ee855f6d5ae15f3c))
* 미니플레이어 리퀴드 글래스 질감 및 비율 개선 ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([12cbba5](https://github.com/oneulddu/Retrine/commit/12cbba5fcdd81090a7e9838d45b8eff47532eaba))
* 미니플레이어 첫 재생 시 제목 표시 지연 수정 ([#402](https://github.com/oneulddu/Retrine/issues/402)) ([0dab19c](https://github.com/oneulddu/Retrine/commit/0dab19c7e9cab9e158ac6a3d6731912d6ca28d2e))
* 미니플레이어 프리셋·자동 테마·시작 애니메이션 및 재시작 바 개선 ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([e5af685](https://github.com/oneulddu/Retrine/commit/e5af68523892595b5c4e0051abede3c6a0568dbf))
* 발매 목록 레이아웃·표시 정보 설정 및 디스코그래피 컨트롤 개선 ([#397](https://github.com/oneulddu/Retrine/issues/397)) ([402a6c4](https://github.com/oneulddu/Retrine/commit/402a6c43778a8cd6bd715bf0368cbc9d725644ea))
* 비주얼 모드 19종 및 시네마 조명·오프라인 씬 루프 추가 ([1c290e3](https://github.com/oneulddu/Retrine/commit/1c290e3938dfd14081d1dfc26fa7ca3a53a3a687))
* 셰이더 멀티터치·벤치마크·실시간 갤러리·로고 효과 개선 ([df2ac46](https://github.com/oneulddu/Retrine/commit/df2ac46dd1b9a2d4b1ad9804a8470eebf212a399))
* 아티스트 디스코그래피 컴필레이션 누락 및 필터 지연 수정 ([#414](https://github.com/oneulddu/Retrine/issues/414)) ([53e8fb0](https://github.com/oneulddu/Retrine/commit/53e8fb04463e786d8f2b5125701aa109e82e4e04))
* 아티스트 릴리즈 스크롤 시 하단 검은 띠·목록 잘림 수정 ([#410](https://github.com/oneulddu/Retrine/issues/410)) ([3a7b0a8](https://github.com/oneulddu/Retrine/commit/3a7b0a8b61efe4c02fcdee2f1f3a02eb6a93f2d4))
* 아티스트 발매 목록 상단 컨트롤 정렬 결정적 배치로 보완 ([#397](https://github.com/oneulddu/Retrine/issues/397)) ([a6c7df9](https://github.com/oneulddu/Retrine/commit/a6c7df9f84bae6960f2cff137313429deed06d4e))
* 아티스트 인기곡 더 보기·접기 시 레이아웃 캐시 재매핑 ([#424](https://github.com/oneulddu/Retrine/issues/424)) ([53b861c](https://github.com/oneulddu/Retrine/commit/53b861ce4ba43b02618a9658a08ef63497c5f786))
* 아티스트 인기곡 분할 접기 시 프리뷰 높이 예약·인계 ([#424](https://github.com/oneulddu/Retrine/issues/424)) ([117b607](https://github.com/oneulddu/Retrine/commit/117b60788834422fc8734f57df69f077c79e7c7b))
* 아티스트 인기곡 전환 배치 애니메이션 비활성화 ([#424](https://github.com/oneulddu/Retrine/issues/424)) ([b964013](https://github.com/oneulddu/Retrine/commit/b964013024964896233f382cc5d26b0364fc0788))
* 앱 전반 Jam 버튼·메뉴 숨김 설정 추가 ([#396](https://github.com/oneulddu/Retrine/issues/396)) ([384372d](https://github.com/oneulddu/Retrine/commit/384372deed3ff9d4c4832e03d8f4b7716d17e768))
* 업스트림 W5-3 리디자인 페이지·탭 바·통계·접근성 개선 포팅 ([3f70810](https://github.com/oneulddu/Retrine/commit/3f70810ec27035776cc7eb41707a05b9ad1521cd))
* 외부 리프레시 후 서명 만료일 안내 개선 ([8b2106e](https://github.com/oneulddu/Retrine/commit/8b2106e8326f9feef92fbf33b17cdec8e4331b69))
* 원격 리스닝 파티 1단계 MVP 릴레이·동기화·UI 추가 ([#352](https://github.com/oneulddu/Retrine/issues/352)) ([c269642](https://github.com/oneulddu/Retrine/commit/c269642a3c3b05712fd02d95a2aae6e0342f38e1))
* 인앱 업데이터 리퀴드 글래스 개편 및 준비 신뢰성 개선 ([40a5259](https://github.com/oneulddu/Retrine/commit/40a5259f7ec142ae819a1962c17df9d7adaadb6c))
* 인앱 업데이터 설정 카드 셰브런 및 값 텍스트 레이아웃 수정 ([#422](https://github.com/oneulddu/Retrine/issues/422)) ([52db03f](https://github.com/oneulddu/Retrine/commit/52db03f780b27b838130b8602628609465af668a))
* 일반 셀 계층의 드로어 중첩 캐러셀 판별 및 재사용 바인딩 해제 ([#429](https://github.com/oneulddu/Retrine/issues/429)) ([284f21e](https://github.com/oneulddu/Retrine/commit/284f21eb022f24dfcd520d6cdacc67a6e9d0cdfd))
* 잠금화면 Canvas 정지·확대와 가사 전환 커버 깜빡임 수정 ([#404](https://github.com/oneulddu/Retrine/issues/404)) ([c13e31f](https://github.com/oneulddu/Retrine/commit/c13e31f6bf571634ebe25d3724fd00461511c3d7))
* 재설계 라디오 지금 재생 중 가로·세로 레이아웃 개선 ([#391](https://github.com/oneulddu/Retrine/issues/391)) ([aac23fc](https://github.com/oneulddu/Retrine/commit/aac23fc9dc13dc15a41b3f635b14e7c519ffbbfb))
* 재설계 프로필 사이드 메뉴 불투명 래퍼 배경 투명화 ([#426](https://github.com/oneulddu/Retrine/issues/426)) ([9b7e6d1](https://github.com/oneulddu/Retrine/commit/9b7e6d196408977c4ae400189db237e300c3af18))
* 재설계 프로필 사이드 메뉴 유리·AMOLED·강조색 추가 ([#407](https://github.com/oneulddu/Retrine/issues/407)) ([06e0c9f](https://github.com/oneulddu/Retrine/commit/06e0c9f0339721c094ef3712058f6d7aecdba421))
* 재설계 프로필 사이드 메뉴에 곡 색상·흐르는 배경 반영 ([#407](https://github.com/oneulddu/Retrine/issues/407)) ([2fe0450](https://github.com/oneulddu/Retrine/commit/2fe0450a9d612008ff5f4e35b7af4ea58c19f7c7)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 재설계 플레이어 메뉴 지연·중복 시트 기본 메뉴 노출 방지 ([#418](https://github.com/oneulddu/Retrine/issues/418)) ([4807425](https://github.com/oneulddu/Retrine/commit/4807425fb51172463df4e1d094438b1595d7659e))
* 재설계 플레이어 콤팩트 가사 줄·성능 개선 및 익스텐션 현지화 ([97d025b](https://github.com/oneulddu/Retrine/commit/97d025b35d67d84a4bd98685ba87b5c1eceb80fd))
* 저장 시트 대비·새 플레이리스트 겹침·재열기 밀림 수정 ([#425](https://github.com/oneulddu/Retrine/issues/425)) ([4951186](https://github.com/oneulddu/Retrine/commit/4951186903073ea0ae7a0f170983547beeea385f))
* 좋아요 화면 곡 추가 행 ImageViewHolder 패스로 지연 배경 깜빡임 수정 ([#424](https://github.com/oneulddu/Retrine/issues/424)) ([ae0a557](https://github.com/oneulddu/Retrine/commit/ae0a557f31ec5b838298e51cf6c50d658a3047fd))
* 좋아요·플레이리스트 검색 전환 시 상단 버튼 겹침 수정 ([#410](https://github.com/oneulddu/Retrine/issues/410)) ([0131064](https://github.com/oneulddu/Retrine/commit/01310647ddf7c609d983bea31ef833bcc69dd5eb))
* 주변 음악 인식 및 실시간 가사 연동 추가 ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([ec99a9d](https://github.com/oneulddu/Retrine/commit/ec99a9d9de26175ce3d1c0ee08f2d8677f703971))
* 통합 탭바 에디터·다층 셰이더·잠금화면 미리보기·녹화 트림 추가 ([9755169](https://github.com/oneulddu/Retrine/commit/97551691f5ec7d2670c9c0c15e292119e6c53ad8))
* 트랙 다운로드 배지 간격·하트 저장 아이콘·긴 제목 E 태그 정렬 수정 ([#410](https://github.com/oneulddu/Retrine/issues/410)) ([556b87f](https://github.com/oneulddu/Retrine/commit/556b87f22950b2695d6c6f1b4fccb499ec7dd6f2))
* 트랙 메뉴 선택 하이라이트 외곽선 색상 사용자 지정 추가 ([#380](https://github.com/oneulddu/Retrine/issues/380)) ([616640f](https://github.com/oneulddu/Retrine/commit/616640f2c709b8b8af68ab3d9e70f3cf241c139d))
* 팔로잉 선택 중 음악 탭 시 전체로 돌아가는 문제 수정 ([#400](https://github.com/oneulddu/Retrine/issues/400)) ([8a27d92](https://github.com/oneulddu/Retrine/commit/8a27d92b79e057c3eae5733a66e46d94bbd18368))
* 팔로잉 필터·발매 카운트다운·AI 배지·파일 앱 열기 추가 ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([b1af8ad](https://github.com/oneulddu/Retrine/commit/b1af8ad49ff084455e1197c5bc917c3b11ab67b1))
* 포커스·갤러리 홈 필터 탭 전환 시 순서 바뀜 수정 ([#412](https://github.com/oneulddu/Retrine/issues/412)) ([e408405](https://github.com/oneulddu/Retrine/commit/e4084056ac79e06cfd9725f86b825b3b89bfddbf))
* 프로필 사이드 메뉴 내 요금제 탭 차단 토글 추가 ([#409](https://github.com/oneulddu/Retrine/issues/409)) ([5cb0dd4](https://github.com/oneulddu/Retrine/commit/5cb0dd4ee677f8b30201d578d6686770e52e3103))
* 플레이어 대기열·음질 선택·메뉴·볼륨·레트로 스타일 W5-2 이식 ([0847f2c](https://github.com/oneulddu/Retrine/commit/0847f2c6641e562899fa30ee53f6a0d39e28fe7c))
* 플레이어 사용자화·다색 라임·가사 영상 공유·후렴구 마커 추가 ([bc559cb](https://github.com/oneulddu/Retrine/commit/bc559cb40df258318ae1fbceca0b8ff23fdec575))
* 홈 편집·라이브러리 4종 레이아웃 및 페이지별 표시 항목 개선 ([e8059c6](https://github.com/oneulddu/Retrine/commit/e8059c60e74f0015d94246ac72fdf7c322b40261))
* 홈 헤더 가로 안전 영역 무한 재귀 수정 및 Home 하네스 갱신 ([e16c6ce](https://github.com/oneulddu/Retrine/commit/e16c6ceef75343a4439097c6d2942abe1a0f63ad))
* 화면 속 화면 가사 레이아웃·캐시·카라오케·배경 프리셋 개선 ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([bd99cb7](https://github.com/oneulddu/Retrine/commit/bd99cb74cd67f88a7725cc13043c644c1469e149))


### Performance

* 업스트림 W5-1 성능·시작 안정성 개선 포팅 ([77091fb](https://github.com/oneulddu/Retrine/commit/77091fbc13bcf382f1791bd780a9d48f4a53d4b5))

<!-- en -->
**English**

### Fixes

* Fixed 3-split ±10s seek gestures not working and player title row disappearing ([#415](https://github.com/oneulddu/Retrine/issues/415)) ([a8caee2](https://github.com/oneulddu/Retrine/commit/a8caee27f32dfe1530a1c9bdf549387a0085e1cf))
* Prevent accidental selection on Apple-style queue swipe and sync edit state ([#427](https://github.com/oneulddu/Retrine/issues/427)) ([37faae1](https://github.com/oneulddu/Retrine/commit/37faae129511c3343d0eea04045b8dcb536a07ff)), closes [#411](https://github.com/oneulddu/Retrine/issues/411)
* Added Apple-style swipe gestures to add and remove queue rows. ([#411](https://github.com/oneulddu/Retrine/issues/411)) ([7186c4d](https://github.com/oneulddu/Retrine/commit/7186c4d72ed8755084ac30a985ee66b80c0f9f97))
* Classified check-platform backup keys and fixed error log violations ([ccb3abd](https://github.com/oneulddu/Retrine/commit/ccb3abd65d6fcd1b0caca98255db6aa29fc79dbd))
* Fixed iPad split-view drag interference and initial scroll for regular playlists ([#417](https://github.com/oneulddu/Retrine/issues/417)) ([d583902](https://github.com/oneulddu/Retrine/commit/d583902d1d3584fa2500afd8a037738c710c78f0))
* Fixed track shifting and top horizontal chip clipping during iPad split drag. ([#417](https://github.com/oneulddu/Retrine/issues/417)) ([91ffa30](https://github.com/oneulddu/Retrine/commit/91ffa3036f0e4c25c04c89caf653bbf7b21a2480))
* Fixed lingering liked artwork, horizontal alignment, and initial scroll on iPad ([#417](https://github.com/oneulddu/Retrine/issues/417)) ([2d6207a](https://github.com/oneulddu/Retrine/commit/2d6207ad988b1e9508c3f0d3a7d64574c7ee087d))
* Applied liquid glass and a top circular button to the Saved in sheet on iOS 26+ ([#365](https://github.com/oneulddu/Retrine/issues/365)) ([6fe3019](https://github.com/oneulddu/Retrine/commit/6fe30191079f8f00d8d5451f074c9bd860186310))
* Improved Apple Music style for the 'Saved in' playlist save sheet ([#365](https://github.com/oneulddu/Retrine/issues/365)) ([dfc0442](https://github.com/oneulddu/Retrine/commit/dfc0442239c065e9b7f28704b635a9873d650e92))
* Added Sing per-song stem cache, auto-collapsing pill, player mixer, and Stage panel. ([461f9fa](https://github.com/oneulddu/Retrine/commit/461f9fa1fc57f348a0df62033a35759855f3ac3a))
* Restored missing featured tracks in artist likes on Spotify 9.2.10 ([#416](https://github.com/oneulddu/Retrine/issues/416)) ([65088fb](https://github.com/oneulddu/Retrine/commit/65088fb2e58154b54612564388c65a2eeaf89b56))
* Fixed 5 host contract and silent fallback issues for Spotify 9.2.10 ([9437b3a](https://github.com/oneulddu/Retrine/commit/9437b3a880b83a4bfef71f8027c3d05c35672bb4))
* Applied the hide setting to the landscape mode player close button. ([#413](https://github.com/oneulddu/Retrine/issues/413)) ([9afbc82](https://github.com/oneulddu/Retrine/commit/9afbc82cf5418a41f8cf9ced516f756d812191e2))
* Enhanced lyrics matching and Retrine DJ, and added Traditional Chinese ([d5bf8d4](https://github.com/oneulddu/Retrine/commit/d5bf8d42366e605fd55c07bda47f9341e19b0196))
* Added independent background setting for the lyrics screen ([#405](https://github.com/oneulddu/Retrine/issues/405)) ([a87f675](https://github.com/oneulddu/Retrine/commit/a87f6756fb898fe64308be1e97db166ef2f183fa))
* Added automatic audio DSP preset switching by track and genre ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([51eb0e2](https://github.com/oneulddu/Retrine/commit/51eb0e22e867f6249bc95e4b71050f8c4c037802))
* Added exclusive solo, mute, and level linking for the spatial instrument mixer, along with stage placement presets. ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([cc3fc17](https://github.com/oneulddu/Retrine/commit/cc3fc1707996e1c47a4cef36589485f96f375bc8))
* Added an option to select the marquee scroll style for long titles and artists ([#403](https://github.com/oneulddu/Retrine/issues/403)) ([9a5e1d3](https://github.com/oneulddu/Retrine/commit/9a5e1d3229a62d59270d018c0ca17877f6f08ddf))
* Added German (Deutsch) translations for UI, settings, and extensions ([#207](https://github.com/oneulddu/Retrine/issues/207)) ([da727c6](https://github.com/oneulddu/Retrine/commit/da727c6f8c10b464d2114e82fc8ea035396c4602))
* Instantly recolor CALayer bitmaps for drawer leading icons and reinforce deferred layout ([#429](https://github.com/oneulddu/Retrine/issues/429)) ([a4a9477](https://github.com/oneulddu/Retrine/commit/a4a947739358bedcfddc752ce1ee4ded560a1fd0))
* Adjusted hook target for the top artist cell in listening statistics ([#382](https://github.com/oneulddu/Retrine/issues/382)) ([f0b1798](https://github.com/oneulddu/Retrine/commit/f0b179873f0975b9db73ed11a625318eb9fead46))
* Fix profile menu leading icon contrast and activity carousel background in light theme ([#429](https://github.com/oneulddu/Retrine/issues/429)) ([6a70ecb](https://github.com/oneulddu/Retrine/commit/6a70ecb33d03484a3469e74b76328deaffe21c9e))
* Added local network web remote and real-time lyrics viewer ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([6026086](https://github.com/oneulddu/Retrine/commit/602608650b8eb963070acdb9fa45bd534f3d37e7))
* Restored custom rail attachment on the redesigned full player progress bar ([#428](https://github.com/oneulddu/Retrine/issues/428)) ([f0c95c6](https://github.com/oneulddu/Retrine/commit/f0c95c6057be904b8c3390638b56fb9ba5113ce9))
* Applied semi-transparent, theme-adaptive fill to the redesigned playlist loading row. ([#419](https://github.com/oneulddu/Retrine/issues/419)) ([cc2396b](https://github.com/oneulddu/Retrine/commit/cc2396b23b68f98851097a4cf997133740b5b023))
* Fixed release popup text overlapping and header flickering at the top when scrolling ([#410](https://github.com/oneulddu/Retrine/issues/410)) ([c2cabf4](https://github.com/oneulddu/Retrine/commit/c2cabf4622a74ace188e160e47622128187c7083))
* Immediately maintains circular album cover when switching tracks in the mini player ([#417](https://github.com/oneulddu/Retrine/issues/417)) ([8536f90](https://github.com/oneulddu/Retrine/commit/8536f909d775d4b7adcda9243f26057b6fe1f214))
* Fixed the mini player's track transition cover, previous button, and the like button right after launch ([#417](https://github.com/oneulddu/Retrine/issues/417)) ([b548ae0](https://github.com/oneulddu/Retrine/commit/b548ae0dae24e1f3e24f6f74ee855f6d5ae15f3c))
* Improved miniplayer liquid glass texture and proportions. ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([12cbba5](https://github.com/oneulddu/Retrine/commit/12cbba5fcdd81090a7e9838d45b8eff47532eaba))
* Fixed delayed title display on initial playback in the miniplayer ([#402](https://github.com/oneulddu/Retrine/issues/402)) ([0dab19c](https://github.com/oneulddu/Retrine/commit/0dab19c7e9cab9e158ac6a3d6731912d6ca28d2e))
* Improved miniplayer presets, auto theme, startup animation, and restart bar ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([e5af685](https://github.com/oneulddu/Retrine/commit/e5af68523892595b5c4e0051abede3c6a0568dbf))
* Release list layout and display info settings, and improved discography controls ([#397](https://github.com/oneulddu/Retrine/issues/397)) ([402a6c4](https://github.com/oneulddu/Retrine/commit/402a6c43778a8cd6bd715bf0368cbc9d725644ea))
* Added 19 visual modes, cinema lighting, and offline scene loops ([1c290e3](https://github.com/oneulddu/Retrine/commit/1c290e3938dfd14081d1dfc26fa7ca3a53a3a687))
* Improved shader multi-touch, benchmark, real-time gallery, and logo effects ([df2ac46](https://github.com/oneulddu/Retrine/commit/df2ac46dd1b9a2d4b1ad9804a8470eebf212a399))
* Fixed missing compilations and filter delays in artist discography ([#414](https://github.com/oneulddu/Retrine/issues/414)) ([53e8fb0](https://github.com/oneulddu/Retrine/commit/53e8fb04463e786d8f2b5125701aa109e82e4e04))
* Fixed bottom black bar and list clipping when scrolling artist releases. ([#410](https://github.com/oneulddu/Retrine/issues/410)) ([3a7b0a8](https://github.com/oneulddu/Retrine/commit/3a7b0a8b61efe4c02fcdee2f1f3a02eb6a93f2d4))
* Improved the alignment of top controls on the artist release list with a deterministic layout ([#397](https://github.com/oneulddu/Retrine/issues/397)) ([a6c7df9](https://github.com/oneulddu/Retrine/commit/a6c7df9f84bae6960f2cff137313429deed06d4e))
* Remap layout cache when expanding or collapsing artist top songs ([#424](https://github.com/oneulddu/Retrine/issues/424)) ([53b861c](https://github.com/oneulddu/Retrine/commit/53b861ce4ba43b02618a9658a08ef63497c5f786))
* Reserve and transfer preview height when split-collapsing artist top songs ([#424](https://github.com/oneulddu/Retrine/issues/424)) ([117b607](https://github.com/oneulddu/Retrine/commit/117b60788834422fc8734f57df69f077c79e7c7b))
* Disable layout animations during artist top song transitions ([#424](https://github.com/oneulddu/Retrine/issues/424)) ([b964013](https://github.com/oneulddu/Retrine/commit/b964013024964896233f382cc5d26b0364fc0788))
* Added setting to hide Jam buttons and menus across the app ([#396](https://github.com/oneulddu/Retrine/issues/396)) ([384372d](https://github.com/oneulddu/Retrine/commit/384372deed3ff9d4c4832e03d8f4b7716d17e768))
* Port upstream W5-3 page redesign, tab bar, statistics, and accessibility improvements ([3f70810](https://github.com/oneulddu/Retrine/commit/3f70810ec27035776cc7eb41707a05b9ad1521cd))
* Improved signature expiration date notice after external refresh ([8b2106e](https://github.com/oneulddu/Retrine/commit/8b2106e8326f9feef92fbf33b17cdec8e4331b69))
* Added Phase 1 MVP relay, sync, and UI for remote listening parties ([#352](https://github.com/oneulddu/Retrine/issues/352)) ([c269642](https://github.com/oneulddu/Retrine/commit/c269642a3c3b05712fd02d95a2aae6e0342f38e1))
* Revamped in-app updater Liquid Glass and improved preparation reliability ([40a5259](https://github.com/oneulddu/Retrine/commit/40a5259f7ec142ae819a1962c17df9d7adaadb6c))
* Fixed the chevron and value text layout in in-app updater settings cards ([#422](https://github.com/oneulddu/Retrine/issues/422)) ([52db03f](https://github.com/oneulddu/Retrine/commit/52db03f780b27b838130b8602628609465af668a))
* Identify nested drawer carousels in standard cell hierarchies and unbind reuse bindings ([#429](https://github.com/oneulddu/Retrine/issues/429)) ([284f21e](https://github.com/oneulddu/Retrine/commit/284f21eb022f24dfcd520d6cdacc67a6e9d0cdfd))
* Fixed lock screen Canvas freeze/zoom and cover flickering during lyrics transitions ([#404](https://github.com/oneulddu/Retrine/issues/404)) ([c13e31f](https://github.com/oneulddu/Retrine/commit/c13e31f6bf571634ebe25d3724fd00461511c3d7))
* Improved portrait and landscape layouts for redesigned Radio Now Playing ([#391](https://github.com/oneulddu/Retrine/issues/391)) ([aac23fc](https://github.com/oneulddu/Retrine/commit/aac23fc9dc13dc15a41b3f635b14e7c519ffbbfb))
* Made the opaque wrapper background of the redesigned profile side menu transparent ([#426](https://github.com/oneulddu/Retrine/issues/426)) ([9b7e6d1](https://github.com/oneulddu/Retrine/commit/9b7e6d196408977c4ae400189db237e300c3af18))
* Redesigned profile side menu and added glass, AMOLED, and accent colors ([#407](https://github.com/oneulddu/Retrine/issues/407)) ([06e0c9f](https://github.com/oneulddu/Retrine/commit/06e0c9f0339721c094ef3712058f6d7aecdba421))
* Applied track colors and a flowing background to the redesigned profile side menu ([#407](https://github.com/oneulddu/Retrine/issues/407)) ([2fe0450](https://github.com/oneulddu/Retrine/commit/2fe0450a9d612008ff5f4e35b7af4ea58c19f7c7)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Prevented default menu display during redesigned player menu delays or duplicate sheets. ([#418](https://github.com/oneulddu/Retrine/issues/418)) ([4807425](https://github.com/oneulddu/Retrine/commit/4807425fb51172463df4e1d094438b1595d7659e))
* Redesigned player compact lyrics line, performance improvements, and extension localization ([97d025b](https://github.com/oneulddu/Retrine/commit/97d025b35d67d84a4bd98685ba87b5c1eceb80fd))
* Fixed save sheet contrast, new playlist overlap, and shifting on reopen. ([#425](https://github.com/oneulddu/Retrine/issues/425)) ([4951186](https://github.com/oneulddu/Retrine/commit/4951186903073ea0ae7a0f170983547beeea385f))
* Fixed delayed background flicker in the add song row on the Likes screen via ImageViewHolder pass. ([#424](https://github.com/oneulddu/Retrine/issues/424)) ([ae0a557](https://github.com/oneulddu/Retrine/commit/ae0a557f31ec5b838298e51cf6c50d658a3047fd))
* Fixed top button overlap when switching between Likes and Playlist search ([#410](https://github.com/oneulddu/Retrine/issues/410)) ([0131064](https://github.com/oneulddu/Retrine/commit/01310647ddf7c609d983bea31ef833bcc69dd5eb))
* Added ambient music recognition and real-time lyrics sync. ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([ec99a9d](https://github.com/oneulddu/Retrine/commit/ec99a9d9de26175ce3d1c0ee08f2d8677f703971))
* Added integrated tab bar editor, multi-layer shaders, lock screen preview, and recording trim ([9755169](https://github.com/oneulddu/Retrine/commit/97551691f5ec7d2670c9c0c15e292119e6c53ad8))
* Fixed track download badge spacing, save heart icon, and E tag alignment for long titles. ([#410](https://github.com/oneulddu/Retrine/issues/410)) ([556b87f](https://github.com/oneulddu/Retrine/commit/556b87f22950b2695d6c6f1b4fccb499ec7dd6f2))
* Added custom outline color for track menu selection highlights ([#380](https://github.com/oneulddu/Retrine/issues/380)) ([616640f](https://github.com/oneulddu/Retrine/commit/616640f2c709b8b8af68ab3d9e70f3cf241c139d))
* Fixed an issue where tapping the Music tab reverted to All while Following was selected. ([#400](https://github.com/oneulddu/Retrine/issues/400)) ([8a27d92](https://github.com/oneulddu/Retrine/commit/8a27d92b79e057c3eae5733a66e46d94bbd18368))
* Added Following filter, release countdown, AI badge, and open in Files app. ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([b1af8ad](https://github.com/oneulddu/Retrine/commit/b1af8ad49ff084455e1197c5bc917c3b11ab67b1))
* Fixed the order changing when switching Focus/Gallery Home filter tabs. ([#412](https://github.com/oneulddu/Retrine/issues/412)) ([e408405](https://github.com/oneulddu/Retrine/commit/e4084056ac79e06cfd9725f86b825b3b89bfddbf))
* Added a toggle to block the Plans tab in the profile side menu ([#409](https://github.com/oneulddu/Retrine/issues/409)) ([5cb0dd4](https://github.com/oneulddu/Retrine/commit/5cb0dd4ee677f8b30201d578d6686770e52e3103))
* Ported retro-style W5-2 player queue, audio quality selection, menu, and volume ([0847f2c](https://github.com/oneulddu/Retrine/commit/0847f2c6641e562899fa30ee53f6a0d39e28fe7c))
* Added player customization, multicolor rhymes, lyric video sharing, and chorus markers. ([bc559cb](https://github.com/oneulddu/Retrine/commit/bc559cb40df258318ae1fbceca0b8ff23fdec575))
* Improved Home editing, 4 library layouts, and page-specific display items. ([e8059c6](https://github.com/oneulddu/Retrine/commit/e8059c60e74f0015d94246ac72fdf7c322b40261))
* Fix infinite recursion in home header horizontal safe area and update Home harness ([e16c6ce](https://github.com/oneulddu/Retrine/commit/e16c6ceef75343a4439097c6d2942abe1a0f63ad))
* Improved Picture-in-Picture lyrics layout, caching, karaoke, and background presets ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([bd99cb7](https://github.com/oneulddu/Retrine/commit/bd99cb74cd67f88a7725cc13043c644c1469e149))

### Performance

* Port upstream W5-1 performance and startup stability improvements ([77091fb](https://github.com/oneulddu/Retrine/commit/77091fbc13bcf382f1791bd780a9d48f4a53d4b5))

## [1.0.5-beta.6](https://github.com/oneulddu/Retrine/compare/v1.0.5-beta.5...v1.0.5-beta.6) (2026-12-27)


### Fixes

* PBKDF2 PRF NULL 생략 PKCS[#12](https://github.com/oneulddu/Retrine/issues/12) 인증서 가져오기 호환성 추가 ([2a68622](https://github.com/oneulddu/Retrine/commit/2a686224179f30ddd4e62373904ee3a5f3bf30b4))
* 가로 플레이어 닫기·가사 도구 버튼 정렬 개선 ([f789cd1](https://github.com/oneulddu/Retrine/commit/f789cd1052a0a391d161243bac50c843a7266b66))
* 가로 플레이어 앨범 커버 여백·둥근 모서리 옵션 추가 ([#392](https://github.com/oneulddu/Retrine/issues/392)) ([0046d07](https://github.com/oneulddu/Retrine/commit/0046d0711c98fc529d68d0f7ee9105532620d48b))
* 가로 플레이어 전체 채움 닫기 버튼 가림 수정 ([25b7b1e](https://github.com/oneulddu/Retrine/commit/25b7b1e15916e15fb6190a811efe3677d0e3a887))
* 검색 가사 일치 행에서 재생 수가 제목에 붙는 문제 수정 ([#385](https://github.com/oneulddu/Retrine/issues/385)) ([2c2f224](https://github.com/oneulddu/Retrine/commit/2c2f224464d4f8e83e410ecf35ced62c1bec62ad))
* 검색 상단 카드 재생 수 표시 시 제목 겹침 수정 ([#385](https://github.com/oneulddu/Retrine/issues/385)) ([24480d3](https://github.com/oneulddu/Retrine/commit/24480d347836ee18e3f568b1d81c97660f9fc680))
* 검색·플레이리스트 트랙 메뉴 초기 크기 지연 확장 수정 ([#378](https://github.com/oneulddu/Retrine/issues/378)) ([8f13e7d](https://github.com/oneulddu/Retrine/commit/8f13e7dd5e57b3a62d19089cac1c0c801c6e2194))
* 라디오 재생 시 미니 플레이어 중복 표시 수정 ([#387](https://github.com/oneulddu/Retrine/issues/387)) ([0497a2d](https://github.com/oneulddu/Retrine/commit/0497a2d1b6c48ef46e2dc25a70b1c80915778dce))
* 모드 설정 최적화 모드 아이콘 타일 색상 통일 ([5840a9d](https://github.com/oneulddu/Retrine/commit/5840a9d9ddc4219078257338ef01310f4931a541))
* 미니플레이어 곡 전환 시 제목 정렬 밀림 및 제목 변경 수정 ([#401](https://github.com/oneulddu/Retrine/issues/401)) ([7548317](https://github.com/oneulddu/Retrine/commit/7548317688c1285410873e1278211e72b27c85f9))
* 배경 파티클 미표시 및 페이지 전체 표시 수정 ([#390](https://github.com/oneulddu/Retrine/issues/390)) ([33bd7ec](https://github.com/oneulddu/Retrine/commit/33bd7ec5708db4110edd2341e9a3ffee4e4598ce))
* 세로 영상 포커스 팬의 대기열 첫 탭 취소 수정 ([#351](https://github.com/oneulddu/Retrine/issues/351)) ([7e7b0e7](https://github.com/oneulddu/Retrine/commit/7e7b0e7fe9ed0fb13fcffb62386d011d3b269752))
* 암호 미설정 기기에서 업데이터 인증서 키체인 폴백 추가 ([4a7ea62](https://github.com/oneulddu/Retrine/commit/4a7ea62e593d5b69d2f9c886bf6ad381ccf27fe3))
* 앨범 아트워크 하단 그림자 잘림 수정 ([#395](https://github.com/oneulddu/Retrine/issues/395)) ([34b6caf](https://github.com/oneulddu/Retrine/commit/34b6caf11a5f623e62c8c2bbcd59c147a9f0209e))
* 앨범 트랙 다운로드 배지 우측 배치 및 래핑 간격 보정 ([e9fe288](https://github.com/oneulddu/Retrine/commit/e9fe288f0105ae3de5e08e59aae038f989e8702e))
* 오디오 효과 헤드폰 설정 검색 영역 간격 수정 ([#393](https://github.com/oneulddu/Retrine/issues/393)) ([74acbec](https://github.com/oneulddu/Retrine/commit/74acbecd7a9edd720bddb8ceafebcad8ac02a1b5))
* 온보딩 광고 제거·프리미엄 위장 스위치 기본값을 켜기로 변경 ([912412a](https://github.com/oneulddu/Retrine/commit/912412a1817817682bcb2cdf5e693ff6eb3c7256))
* 인앱 업데이터 인증서 가져오기 실패 원인 수정 ([b8d1c28](https://github.com/oneulddu/Retrine/commit/b8d1c28fb4e85690d79d28daf82251aa9728b671))
* 재설계 플레이어 가사 가로 모드 버튼 숨김 옵션 추가 ([#389](https://github.com/oneulddu/Retrine/issues/389)) ([86c0928](https://github.com/oneulddu/Retrine/commit/86c09288e2de809f201267d476bec778a4085daf))
* 재설계 홈 상단 바 아래 첫 섹션 여백 확대 ([#386](https://github.com/oneulddu/Retrine/issues/386)) ([42c209a](https://github.com/oneulddu/Retrine/commit/42c209a244bce25758742ff7e5f8bea3958f856a))
* 접힌 탭바에서 설정 검색·재시작 바 위치 추적 ([fcf5026](https://github.com/oneulddu/Retrine/commit/fcf5026fe0c7b727990d94023f4cf0209ec8f8d6))
* 컴팩트 미니플레이어 접힘 시 양옆 원형 버튼 높이 일치 ([ab6acc1](https://github.com/oneulddu/Retrine/commit/ab6acc112d34cc6a88fc69c52e95bb4e67bb2d7d))
* 트랙 메뉴 순서·초기 크기·다중 줄 선택 하이라이트 수정 ([#378](https://github.com/oneulddu/Retrine/issues/378)) ([b043ac2](https://github.com/oneulddu/Retrine/commit/b043ac2e16e0cecdd78bb1ad0cf176c824d4916a))
* 트랙 전환 시 재설계 플레이어 제목 줄 압축 오류 수정 ([#394](https://github.com/oneulddu/Retrine/issues/394)) ([c0fd03a](https://github.com/oneulddu/Retrine/commit/c0fd03ab030866b0dabdc4a5991de4b9e13aa28c))
* 홈 필터 탭 전환 시 순서 바뀜·중복 표시 수정 ([#398](https://github.com/oneulddu/Retrine/issues/398)) ([0d3a280](https://github.com/oneulddu/Retrine/commit/0d3a280a9bd1887da21ea4e13f283d9ea04fd365))

<!-- en -->
**English**

### Fixes

* Added compatibility for importing PKCS[#12](https://github.com/oneulddu/Retrine/issues/12) certificates with omitted PBKDF2 PRF NULL ([2a68622](https://github.com/oneulddu/Retrine/commit/2a686224179f30ddd4e62373904ee3a5f3bf30b4))
* Improved alignment of the close and lyrics tool buttons in the landscape player ([f789cd1](https://github.com/oneulddu/Retrine/commit/f789cd1052a0a391d161243bac50c843a7266b66))
* Added margin and rounded corner options for the landscape player album cover ([#392](https://github.com/oneulddu/Retrine/issues/392)) ([0046d07](https://github.com/oneulddu/Retrine/commit/0046d0711c98fc529d68d0f7ee9105532620d48b))
* Fixed the close button being obscured in landscape player fill mode. ([25b7b1e](https://github.com/oneulddu/Retrine/commit/25b7b1e15916e15fb6190a811efe3677d0e3a887))
* Fixed an issue where the play count was appended to the title in search lyrics match rows. ([#385](https://github.com/oneulddu/Retrine/issues/385)) ([2c2f224](https://github.com/oneulddu/Retrine/commit/2c2f224464d4f8e83e410ecf35ced62c1bec62ad))
* Fixed title overlap when displaying play count on top search cards. ([#385](https://github.com/oneulddu/Retrine/issues/385)) ([24480d3](https://github.com/oneulddu/Retrine/commit/24480d347836ee18e3f568b1d81c97660f9fc680))
* Fixed delayed initial expansion of the track menu in search and playlists. ([#378](https://github.com/oneulddu/Retrine/issues/378)) ([8f13e7d](https://github.com/oneulddu/Retrine/commit/8f13e7dd5e57b3a62d19089cac1c0c801c6e2194))
* Fixed duplicate mini-player display during radio playback ([#387](https://github.com/oneulddu/Retrine/issues/387)) ([0497a2d](https://github.com/oneulddu/Retrine/commit/0497a2d1b6c48ef46e2dc25a70b1c80915778dce))
* Optimized mode settings and unified mode icon tile colors ([5840a9d](https://github.com/oneulddu/Retrine/commit/5840a9d9ddc4219078257338ef01310f4931a541))
* Fixed title misalignment and update issues when switching tracks in the mini-player. ([#401](https://github.com/oneulddu/Retrine/issues/401)) ([7548317](https://github.com/oneulddu/Retrine/commit/7548317688c1285410873e1278211e72b27c85f9))
* Fixed background particles not displaying and full-page display ([#390](https://github.com/oneulddu/Retrine/issues/390)) ([33bd7ec](https://github.com/oneulddu/Retrine/commit/33bd7ec5708db4110edd2341e9a3ffee4e4598ce))
* Fixed an issue where the first tap in the queue was canceled for vertical video focus pan ([#351](https://github.com/oneulddu/Retrine/issues/351)) ([7e7b0e7](https://github.com/oneulddu/Retrine/commit/7e7b0e7fe9ed0fb13fcffb62386d011d3b269752))
* Added updater certificate keychain fallback on devices without a passcode ([4a7ea62](https://github.com/oneulddu/Retrine/commit/4a7ea62e593d5b69d2f9c886bf6ad381ccf27fe3))
* Fixed bottom shadow clipping on album artwork ([#395](https://github.com/oneulddu/Retrine/issues/395)) ([34b6caf](https://github.com/oneulddu/Retrine/commit/34b6caf11a5f623e62c8c2bbcd59c147a9f0209e))
* Right-aligned album track download badges and adjusted wrapping spacing ([e9fe288](https://github.com/oneulddu/Retrine/commit/e9fe288f0105ae3de5e08e59aae038f989e8702e))
* Fixed search area spacing in audio effect headphone settings. ([#393](https://github.com/oneulddu/Retrine/issues/393)) ([74acbec](https://github.com/oneulddu/Retrine/commit/74acbecd7a9edd720bddb8ceafebcad8ac02a1b5))
* Removed onboarding ads and set the default premium camouflage switch to on ([912412a](https://github.com/oneulddu/Retrine/commit/912412a1817817682bcb2cdf5e693ff6eb3c7256))
* Fixed certificate import failure in the in-app updater ([b8d1c28](https://github.com/oneulddu/Retrine/commit/b8d1c28fb4e85690d79d28daf82251aa9728b671))
* Added an option to hide the landscape mode button in redesigned player lyrics ([#389](https://github.com/oneulddu/Retrine/issues/389)) ([86c0928](https://github.com/oneulddu/Retrine/commit/86c09288e2de809f201267d476bec778a4085daf))
* Increased spacing below the top bar for the first section on the redesigned Home. ([#386](https://github.com/oneulddu/Retrine/issues/386)) ([42c209a](https://github.com/oneulddu/Retrine/commit/42c209a244bce25758742ff7e5f8bea3958f856a))
* Track position of settings search and restart bar in collapsed tab bar ([fcf5026](https://github.com/oneulddu/Retrine/commit/fcf5026fe0c7b727990d94023f4cf0209ec8f8d6))
* Aligned the height of circular buttons on both sides when the compact mini-player is collapsed ([ab6acc1](https://github.com/oneulddu/Retrine/commit/ab6acc112d34cc6a88fc69c52e95bb4e67bb2d7d))
* Fixed track menu order, initial size, and multi-line selection highlight. ([#378](https://github.com/oneulddu/Retrine/issues/378)) ([b043ac2](https://github.com/oneulddu/Retrine/commit/b043ac2e16e0cecdd78bb1ad0cf176c824d4916a))
* Fixed redesigned player title line compression issue when switching tracks. ([#394](https://github.com/oneulddu/Retrine/issues/394)) ([c0fd03a](https://github.com/oneulddu/Retrine/commit/c0fd03ab030866b0dabdc4a5991de4b9e13aa28c))
* Fixed reordering and duplicate display issues when switching Home filter tabs. ([#398](https://github.com/oneulddu/Retrine/issues/398)) ([0d3a280](https://github.com/oneulddu/Retrine/commit/0d3a280a9bd1887da21ea4e13f283d9ea04fd365))

## [1.0.5-beta.5](https://github.com/oneulddu/Retrine/compare/v1.0.5-beta.4...v1.0.5-beta.5) (2026-12-26)


### Fixes

* Clover 가사 비주얼라이저·잠금화면 카드·탭바 셰이더 및 씬 비디오 추가 ([45f1042](https://github.com/oneulddu/Retrine/commit/45f104283f42b3d76432ddde67730980e850cacb))
* DJ 음성 선택기 닫기 버튼 시인성과 탭 막대 셰이더 중복·번역 수정 ([8ae5275](https://github.com/oneulddu/Retrine/commit/8ae52757e48d2d3ca4a508e7ab2bef3d3f067d5c))
* iOS 26 화면 전환 중 상세 내비게이션 바 외관 변경 지연 ([#376](https://github.com/oneulddu/Retrine/issues/376)) ([30572bd](https://github.com/oneulddu/Retrine/commit/30572bd1be765587ee2a30fbe4544b82077150fd))
* phone.py 앱 기동 직후 드라이버 연결 끊김 재시도 추가 ([7582c42](https://github.com/oneulddu/Retrine/commit/7582c42b5cea70c57976377248e68f8970922bdc))
* PiP 가사 세로 중앙 배치 및 위치 설정 추가 ([#374](https://github.com/oneulddu/Retrine/issues/374)) ([389801a](https://github.com/oneulddu/Retrine/commit/389801ae372d7bc8b871a93f9482c6750330dbc7))
* Pixie 다운로드 목록 새로고침 시 대기 상태 트랙 누락 수정 ([#370](https://github.com/oneulddu/Retrine/issues/370)) ([5705bf9](https://github.com/oneulddu/Retrine/commit/5705bf92bb6529fb1a7344b9b88561db7bb6469c))
* Retrine DJ 하이브리드 확장 및 앱 아이콘 스튜디오·팩 추가 ([f4f89c0](https://github.com/oneulddu/Retrine/commit/f4f89c05f4c8944d41e7848357f3c15fc381fb04))
* Show all 필터 칩 선택 동기화 및 전체 카탈로그 병렬 로딩 개선 ([#288](https://github.com/oneulddu/Retrine/issues/288)) ([ce3251a](https://github.com/oneulddu/Retrine/commit/ce3251a55d7bdd41ffc06b1ecb2c2efa3d3b90a2))
* 가사 PiP 레이아웃·카라오케·중단 큐잉·핀치 제스처 개선 ([28a55cd](https://github.com/oneulddu/Retrine/commit/28a55cd829c3dcfff3161661c16b92285a73059e))
* 검색 다중 선택 및 네이티브 전체 디스코그래피 커스텀 지원 ([#327](https://github.com/oneulddu/Retrine/issues/327), [#288](https://github.com/oneulddu/Retrine/issues/288)) ([a12752a](https://github.com/oneulddu/Retrine/commit/a12752ac9ef73be70b0e238eac30b8100acd016c))
* 곡 크레딧에서 아티스트 탭 시 플레이어·시트 미닫힘 수정 ([#382](https://github.com/oneulddu/Retrine/issues/382)) ([41ee7f7](https://github.com/oneulddu/Retrine/commit/41ee7f7036421ad1565d26bea11dbab4687d5697))
* 긴 트랙 제목 재사용 시 앨범 행 높이 누적 방지 ([#379](https://github.com/oneulddu/Retrine/issues/379)) ([5f2ea1b](https://github.com/oneulddu/Retrine/commit/5f2ea1b6ebd348da521be8993a73051dffa1c7e0))
* 내장 스피커 기기 아이콘 표시 옵션 추가 ([#320](https://github.com/oneulddu/Retrine/issues/320)) ([f299d0d](https://github.com/oneulddu/Retrine/commit/f299d0daaf3eab516fa6b86e01ca3a365e53566d))
* 듣기 통계 상위 아티스트 커스텀 사진 재사용 누락 보완 ([#382](https://github.com/oneulddu/Retrine/issues/382)) ([993774b](https://github.com/oneulddu/Retrine/commit/993774b17ec803a764a6ca33db59098271e6da86))
* 라디오 LIVE 재생 화면·독립 탭 페이지·지역 방송국 확장 ([#342](https://github.com/oneulddu/Retrine/issues/342), [#343](https://github.com/oneulddu/Retrine/issues/343), [#344](https://github.com/oneulddu/Retrine/issues/344)) ([5716fb8](https://github.com/oneulddu/Retrine/commit/5716fb865011bb20b432e952c81ea480a82e86be))
* 무료 계정에서 비표준 플레이어 스타일이 숨겨지는 문제 수정 ([#368](https://github.com/oneulddu/Retrine/issues/368)) ([2d5146d](https://github.com/oneulddu/Retrine/commit/2d5146d90de40fb56796cc8518df9fafe62d8d3a))
* 발매 유형 변경 시 앨범 헤더·최신 발매·전체 목록 반영 ([#288](https://github.com/oneulddu/Retrine/issues/288)) ([c142863](https://github.com/oneulddu/Retrine/commit/c14286390ebbf09fc076180b69dc21efc02c6362))
* 배경 파티클 오버레이와 홈 추천 카드 스타일 추가 ([#348](https://github.com/oneulddu/Retrine/issues/348), [#355](https://github.com/oneulddu/Retrine/issues/355)) ([0d1f031](https://github.com/oneulddu/Retrine/commit/0d1f031cf8a320587733d31f444a6708b79ac8e5))
* 시각 모드·강조색 배경 틴트·컨트롤 블러·저전력 최적화 추가 ([fb4eb91](https://github.com/oneulddu/Retrine/commit/fb4eb91fe8dfb213e366650ee4c439cd7fa9d8b5))
* 아티스트 로고 로딩 중 원본 이름 깜빡임 방지 ([#334](https://github.com/oneulddu/Retrine/issues/334)) ([91a6569](https://github.com/oneulddu/Retrine/commit/91a65698e4b774a34564877d59af40b752ca7ebf))
* 아티스트 상단 바·팔로잉 전환 깜빡임·미니플레이어 표지 공백 수정 ([#338](https://github.com/oneulddu/Retrine/issues/338)) ([7f6f040](https://github.com/oneulddu/Retrine/commit/7f6f04066def24aeaad4d4c6bfa44dce372747e7))
* 앨범 검색 다중 선택 원 탭 미작동 수정 ([#378](https://github.com/oneulddu/Retrine/issues/378)) ([439af06](https://github.com/oneulddu/Retrine/commit/439af06b34813a45038b794ff96b6167d0462008))
* 앱 레이아웃 4종·홈 선반 관리·폴더 사진·Fanart 로고 추가 ([acf6b96](https://github.com/oneulddu/Retrine/commit/acf6b961b0c3b581dabde021fe1980804730ffa8))
* 앱 복귀 시 풀스크린 스틸과 진행 막대 초기 표시 동기화 ([#376](https://github.com/oneulddu/Retrine/issues/376)) ([9e6831c](https://github.com/oneulddu/Retrine/commit/9e6831cc72ee4ad2ad1b5ed4dd545d79d47635a9))
* 온디바이스 AutoMix 편집기·무대 확장·노래방 48kHz 지원 통합 ([a7cda4f](https://github.com/oneulddu/Retrine/commit/a7cda4f21cf0b2acc9f7b60f4f2afc626edf0663))
* 이탈리아어(Italiano) UI·설정·확장 번역 추가 ([db5a6ed](https://github.com/oneulddu/Retrine/commit/db5a6ed365f1bc997f60899af30d582f79338b9f))
* 잠금화면 메타데이터 재전송 경합 수정 ([#376](https://github.com/oneulddu/Retrine/issues/376)) ([a2717e4](https://github.com/oneulddu/Retrine/commit/a2717e4bec5f1c3a052302a6ba9cd7605e10d92f))
* 재설계 미니플레이어 곡 전환 시 표지·제목 표시 지연 수정 ([#366](https://github.com/oneulddu/Retrine/issues/366)) ([a8f9411](https://github.com/oneulddu/Retrine/commit/a8f94115a23545a2802b57e44b5ab76d4ff09adc))
* 재설계 트랙 메뉴에 앨범·공동 아티스트 헤더 표시 ([#378](https://github.com/oneulddu/Retrine/issues/378)) ([40a2879](https://github.com/oneulddu/Retrine/commit/40a2879fac0c1d370292bcdb3e312dc6f6edde79))
* 재설계 플레이어 푸터 버튼 탭이 상위 팬 제스처에 취소되던 문제 수정 ([#351](https://github.com/oneulddu/Retrine/issues/351)) ([fbcca10](https://github.com/oneulddu/Retrine/commit/fbcca10168ecd8240b9cdd4765c271b37a17c929))
* 전체 플레이어 커버 회수·앱 복귀 시 레이아웃 튐 방지 ([#377](https://github.com/oneulddu/Retrine/issues/377)) ([7c88a9a](https://github.com/oneulddu/Retrine/commit/7c88a9a763c38e21ac275fff8650d326f5c8ec7a))
* 좋아요 표시한 곡 추가 버튼 리퀴드 글래스 기본 활성화 복구 ([#378](https://github.com/oneulddu/Retrine/issues/378)) ([f3e9b7f](https://github.com/oneulddu/Retrine/commit/f3e9b7fcb1645145c20abbf7fd468b3b7ae71cca))
* 트랙 메뉴 순서·숨김 반영 및 Lyrics Line 설정 추가 ([#378](https://github.com/oneulddu/Retrine/issues/378)) ([90aec3b](https://github.com/oneulddu/Retrine/commit/90aec3b8f1006c50f4aee826c13e93b1be8a95d0))
* 트랙 메뉴 헤더에 피처링 대신 앨범 대표 아티스트 표시 ([#378](https://github.com/oneulddu/Retrine/issues/378)) ([1876f81](https://github.com/oneulddu/Retrine/commit/1876f813d19ba774fa4e50e27c9e3d567172dacb))
* 플레이리스트 내 미니플레이어 곡 전환 시 튀는 현상·표지 공백 수정 ([#375](https://github.com/oneulddu/Retrine/issues/375)) ([3387083](https://github.com/oneulddu/Retrine/commit/33870837858a5d7a93816d51f91b78fc313faa04))
* 플레이어 닫힘 전환 시 미니 플레이어 블러 정규화 해제 ([#376](https://github.com/oneulddu/Retrine/issues/376)) ([7209ac2](https://github.com/oneulddu/Retrine/commit/7209ac26d4327de176efe01afc366790dae752fd))


### Performance

* 홈 스크롤·페이지 진입 지연과 미캐시 Swift 클래스 조회 수정 ([#338](https://github.com/oneulddu/Retrine/issues/338)) ([1bd1b1b](https://github.com/oneulddu/Retrine/commit/1bd1b1bfb94eaeadd9ef62f10f6f2c7cd32551c8))

<!-- en -->
**English**

### Fixes

* Added Clover lyrics visualizer, lock screen card, tab bar shader, and scene video ([45f1042](https://github.com/oneulddu/Retrine/commit/45f104283f42b3d76432ddde67730980e850cacb))
* Fixed DJ voice selector close button visibility, tab bar shader duplication, and translation issues. ([8ae5275](https://github.com/oneulddu/Retrine/commit/8ae52757e48d2d3ca4a508e7ab2bef3d3f067d5c))
* Delayed detail navigation bar appearance changes during screen transitions on iOS 26 ([#376](https://github.com/oneulddu/Retrine/issues/376)) ([30572bd](https://github.com/oneulddu/Retrine/commit/30572bd1be765587ee2a30fbe4544b82077150fd))
* Added retry for driver disconnection immediately after phone.py app launch ([7582c42](https://github.com/oneulddu/Retrine/commit/7582c42b5cea70c57976377248e68f8970922bdc))
* Added vertical centering and position settings for PiP lyrics ([#374](https://github.com/oneulddu/Retrine/issues/374)) ([389801a](https://github.com/oneulddu/Retrine/commit/389801ae372d7bc8b871a93f9482c6750330dbc7))
* Fixed missing queued tracks when refreshing the Pixie download list ([#370](https://github.com/oneulddu/Retrine/issues/370)) ([5705bf9](https://github.com/oneulddu/Retrine/commit/5705bf92bb6529fb1a7344b9b88561db7bb6469c))
* Added Retrine DJ Hybrid expansion and App Icon Studio & packs ([f4f89c0](https://github.com/oneulddu/Retrine/commit/f4f89c05f4c8944d41e7848357f3c15fc381fb04))
* Synchronized Show all filter chip selection and improved parallel loading for the full catalog ([#288](https://github.com/oneulddu/Retrine/issues/288)) ([ce3251a](https://github.com/oneulddu/Retrine/commit/ce3251a55d7bdd41ffc06b1ecb2c2efa3d3b90a2))
* Improved lyrics PiP layout, karaoke, interruption queuing, and pinch gestures ([28a55cd](https://github.com/oneulddu/Retrine/commit/28a55cd829c3dcfff3161661c16b92285a73059e))
* Support for search multi-select and native full discography customization ([#327](https://github.com/oneulddu/Retrine/issues/327), [#288](https://github.com/oneulddu/Retrine/issues/288)) ([a12752a](https://github.com/oneulddu/Retrine/commit/a12752ac9ef73be70b0e238eac30b8100acd016c))
* Fixed the player and sheet not closing when tapping an artist in song credits ([#382](https://github.com/oneulddu/Retrine/issues/382)) ([41ee7f7](https://github.com/oneulddu/Retrine/commit/41ee7f7036421ad1565d26bea11dbab4687d5697))
* Prevent album row height accumulation when reusing long track titles ([#379](https://github.com/oneulddu/Retrine/issues/379)) ([5f2ea1b](https://github.com/oneulddu/Retrine/commit/5f2ea1b6ebd348da521be8993a73051dffa1c7e0))
* Added an option to display the built-in speaker device icon ([#320](https://github.com/oneulddu/Retrine/issues/320)) ([f299d0d](https://github.com/oneulddu/Retrine/commit/f299d0daaf3eab516fa6b86e01ca3a365e53566d))
* Fixed missing reuse of custom photos for top artists in listening stats. ([#382](https://github.com/oneulddu/Retrine/issues/382)) ([993774b](https://github.com/oneulddu/Retrine/commit/993774b17ec803a764a6ca33db59098271e6da86))
* Radio LIVE playback screen, standalone tab page, and regional station expansion ([#342](https://github.com/oneulddu/Retrine/issues/342), [#343](https://github.com/oneulddu/Retrine/issues/343), [#344](https://github.com/oneulddu/Retrine/issues/344)) ([5716fb8](https://github.com/oneulddu/Retrine/commit/5716fb865011bb20b432e952c81ea480a82e86be))
* Fixed non-standard player styles being hidden on free accounts ([#368](https://github.com/oneulddu/Retrine/issues/368)) ([2d5146d](https://github.com/oneulddu/Retrine/commit/2d5146d90de40fb56796cc8518df9fafe62d8d3a))
* Reflect release type changes in the album header, latest releases, and full list ([#288](https://github.com/oneulddu/Retrine/issues/288)) ([c142863](https://github.com/oneulddu/Retrine/commit/c14286390ebbf09fc076180b69dc21efc02c6362))
* Added background particle overlay and home recommendation card styles ([#348](https://github.com/oneulddu/Retrine/issues/348), [#355](https://github.com/oneulddu/Retrine/issues/355)) ([0d1f031](https://github.com/oneulddu/Retrine/commit/0d1f031cf8a320587733d31f444a6708b79ac8e5))
* Added visual mode, accent color background tint, control blur, and low-power optimization. ([fb4eb91](https://github.com/oneulddu/Retrine/commit/fb4eb91fe8dfb213e366650ee4c439cd7fa9d8b5))
* Prevent original name from flickering while artist logo is loading ([#334](https://github.com/oneulddu/Retrine/issues/334)) ([91a6569](https://github.com/oneulddu/Retrine/commit/91a65698e4b774a34564877d59af40b752ca7ebf))
* Fixed artist top bar, following toggle flickering, and blank mini-player covers ([#338](https://github.com/oneulddu/Retrine/issues/338)) ([7f6f040](https://github.com/oneulddu/Retrine/commit/7f6f04066def24aeaad4d4c6bfa44dce372747e7))
* Fixed one-tap not working in album search multi-select ([#378](https://github.com/oneulddu/Retrine/issues/378)) ([439af06](https://github.com/oneulddu/Retrine/commit/439af06b34813a45038b794ff96b6167d0462008))
* Added 4 app layouts, home shelf management, folder photos, and Fanart logos ([acf6b96](https://github.com/oneulddu/Retrine/commit/acf6b961b0c3b581dabde021fe1980804730ffa8))
* Synchronized the initial display of the fullscreen still and progress bar when returning to the app. ([#376](https://github.com/oneulddu/Retrine/issues/376)) ([9e6831c](https://github.com/oneulddu/Retrine/commit/9e6831cc72ee4ad2ad1b5ed4dd545d79d47635a9))
* Integrated on-device AutoMix editor, stage expansion, and 48kHz karaoke support ([a7cda4f](https://github.com/oneulddu/Retrine/commit/a7cda4f21cf0b2acc9f7b60f4f2afc626edf0663))
* Added Italian (Italiano) translations for UI, settings, and extensions ([db5a6ed](https://github.com/oneulddu/Retrine/commit/db5a6ed365f1bc997f60899af30d582f79338b9f))
* Fixed a race condition in lock screen metadata retransmission. ([#376](https://github.com/oneulddu/Retrine/issues/376)) ([a2717e4](https://github.com/oneulddu/Retrine/commit/a2717e4bec5f1c3a052302a6ba9cd7605e10d92f))
* Fixed delayed cover art and title display when switching tracks in the redesigned mini-player ([#366](https://github.com/oneulddu/Retrine/issues/366)) ([a8f9411](https://github.com/oneulddu/Retrine/commit/a8f94115a23545a2802b57e44b5ab76d4ff09adc))
* Display album and collaborating artist headers in the redesigned track menu ([#378](https://github.com/oneulddu/Retrine/issues/378)) ([40a2879](https://github.com/oneulddu/Retrine/commit/40a2879fac0c1d370292bcdb3e312dc6f6edde79))
* Fixed an issue where redesigned player footer button taps were canceled by parent pan gestures ([#351](https://github.com/oneulddu/Retrine/issues/351)) ([fbcca10](https://github.com/oneulddu/Retrine/commit/fbcca10168ecd8240b9cdd4765c271b37a17c929))
* Prevent layout jumping when dismissing the full player or returning to the app ([#377](https://github.com/oneulddu/Retrine/issues/377)) ([7c88a9a](https://github.com/oneulddu/Retrine/commit/7c88a9a763c38e21ac275fff8650d326f5c8ec7a))
* Restored Liquid Glass enabled by default for the Add to Liked Songs button ([#378](https://github.com/oneulddu/Retrine/issues/378)) ([f3e9b7f](https://github.com/oneulddu/Retrine/commit/f3e9b7fcb1645145c20abbf7fd468b3b7ae71cca))
* Applied track menu reordering and hiding, and added Lyrics Line settings ([#378](https://github.com/oneulddu/Retrine/issues/378)) ([90aec3b](https://github.com/oneulddu/Retrine/commit/90aec3b8f1006c50f4aee826c13e93b1be8a95d0))
* Display the album artist instead of featured artists in the track menu header ([#378](https://github.com/oneulddu/Retrine/issues/378)) ([1876f81](https://github.com/oneulddu/Retrine/commit/1876f813d19ba774fa4e50e27c9e3d567172dacb))
* Fixed stuttering and blank cover art when switching tracks in the playlist mini-player ([#375](https://github.com/oneulddu/Retrine/issues/375)) ([3387083](https://github.com/oneulddu/Retrine/commit/33870837858a5d7a93816d51f91b78fc313faa04))
* Disabled mini-player blur normalization during player close transition ([#376](https://github.com/oneulddu/Retrine/issues/376)) ([7209ac2](https://github.com/oneulddu/Retrine/commit/7209ac26d4327de176efe01afc366790dae752fd))

### Performance

* Fixed home scrolling and page entry delays, and uncached Swift class lookups ([#338](https://github.com/oneulddu/Retrine/issues/338)) ([1bd1b1b](https://github.com/oneulddu/Retrine/commit/1bd1b1bfb94eaeadd9ef62f10f6f2c7cd32551c8))

## [1.0.5-beta.4](https://github.com/oneulddu/Retrine/compare/v1.0.5-beta.3...v1.0.5-beta.4) (2026-12-25)


### Fixes

* Retrine DJ 취향 학습과 선곡·요청·재생 흐름 개선 ([9eab12f](https://github.com/oneulddu/Retrine/commit/9eab12f1a907ec37e4da5bd0e12c5c887bec3833))
* 가사·번역 저장과 잠금 화면의 곡 전환 개선 ([053d606](https://github.com/oneulddu/Retrine/commit/053d6062aaa039c30e592ea0ab97a669a77799c9))
* 동명이인 인기곡 중복 시 아티스트 애니메이션 아트워크 매칭 개선 ([#362](https://github.com/oneulddu/Retrine/issues/362)) ([53eb0f8](https://github.com/oneulddu/Retrine/commit/53eb0f8752628f07ad2ac4b601b46728617b2d47))
* 리디자인 미니 플레이어 유리 음영의 직사각형 모서리 노출 수정 ([#361](https://github.com/oneulddu/Retrine/issues/361)) ([16fabb8](https://github.com/oneulddu/Retrine/commit/16fabb840af7080fe68daa84235b1c740335a5a1))
* 리디자인 페이지와 탭 바의 탐색·접근성 및 커버 표시 개선 ([7698078](https://github.com/oneulddu/Retrine/commit/769807868482bd99a412e05d4c2e37cad500ff6e))
* 사용자 글꼴 사용 시 깊은 물 플레이어 스타일 크래시 수정 ([#363](https://github.com/oneulddu/Retrine/issues/363)) ([7afd37c](https://github.com/oneulddu/Retrine/commit/7afd37c7ea1341ac165638dba64ff82a2b3bbb96))
* 사용자 인증서로 Retrine 앱 내 업데이트 지원 ([a9e847b](https://github.com/oneulddu/Retrine/commit/a9e847b12424d041d83b70e6945527f0584f7efa))
* 설정 표시 방식과 글꼴 미리보기, 미니 플레이어 및 Pixie 화면 개선 ([68cc18d](https://github.com/oneulddu/Retrine/commit/68cc18dc9306f7de4eb30cdbaee2619cc8203fe6))
* 오디오와 노래방 재생 보정 및 청취 통계 개선 ([f7732a9](https://github.com/oneulddu/Retrine/commit/f7732a9c642209c9d1f9a89a9b5f1492cd765407))
* 진단 드라이버의 UIWindow 프레임과 표시 판정 수정 ([#360](https://github.com/oneulddu/Retrine/issues/360)) ([2d266e5](https://github.com/oneulddu/Retrine/commit/2d266e5de055296d79fe8175b35ce83cc298c692))
* 플레이어 실시간 꾸미기와 가로 화면·미니 플레이어 개선 ([4f92cf3](https://github.com/oneulddu/Retrine/commit/4f92cf30a52cde5168acb821a63f193544b6b040))
* 하네스 영수증 캐시에서 불필요한 재실행 원인 제거 ([f9eff61](https://github.com/oneulddu/Retrine/commit/f9eff6185e54bb9d4884e927c4fcb5bb85e28886))
* 홈 갱신과 재시작 안정성 및 셰이더 팩 가져오기 개선 ([93157bc](https://github.com/oneulddu/Retrine/commit/93157bc395db2a5b614191f045f5ff00a2c22f02))


### Performance

* 배경 중첩 탐색·아티스트 선제가공·좋아요 반복 순회 완화 ([#338](https://github.com/oneulddu/Retrine/issues/338)) ([b5fb0c4](https://github.com/oneulddu/Retrine/commit/b5fb0c4d3a3b54ae014c102efd0db856f8563bd3))

<!-- en -->
**English**

### Fixes

* Improved Retrine DJ preference learning and track selection, request, and playback flows ([9eab12f](https://github.com/oneulddu/Retrine/commit/9eab12f1a907ec37e4da5bd0e12c5c887bec3833))
* Improved lyrics and translation saving, and lock screen track switching ([053d606](https://github.com/oneulddu/Retrine/commit/053d6062aaa039c30e592ea0ab97a669a77799c9))
* Improved artist animated artwork matching when top songs overlap for artists with the same name ([#362](https://github.com/oneulddu/Retrine/issues/362)) ([53eb0f8](https://github.com/oneulddu/Retrine/commit/53eb0f8752628f07ad2ac4b601b46728617b2d47))
* Fixed visible rectangular corners on the redesigned mini-player glass shadow ([#361](https://github.com/oneulddu/Retrine/issues/361)) ([16fabb8](https://github.com/oneulddu/Retrine/commit/16fabb840af7080fe68daa84235b1c740335a5a1))
* Improved navigation, accessibility, and cover display on redesigned pages and the tab bar ([7698078](https://github.com/oneulddu/Retrine/commit/769807868482bd99a412e05d4c2e37cad500ff6e))
* Fixed a crash in the Deep Water player style when using custom fonts ([#363](https://github.com/oneulddu/Retrine/issues/363)) ([7afd37c](https://github.com/oneulddu/Retrine/commit/7afd37c7ea1341ac165638dba64ff82a2b3bbb96))
* Support Retrine in-app updates using user certificates ([a9e847b](https://github.com/oneulddu/Retrine/commit/a9e847b12424d041d83b70e6945527f0584f7efa))
* Improved settings display, font preview, mini player, and Pixie screen ([68cc18d](https://github.com/oneulddu/Retrine/commit/68cc18dc9306f7de4eb30cdbaee2619cc8203fe6))
* Audio and karaoke playback adjustments and improved listening statistics ([f7732a9](https://github.com/oneulddu/Retrine/commit/f7732a9c642209c9d1f9a89a9b5f1492cd765407))
* Fixed UIWindow frame and visibility determination in the diagnostic driver. ([#360](https://github.com/oneulddu/Retrine/issues/360)) ([2d266e5](https://github.com/oneulddu/Retrine/commit/2d266e5de055296d79fe8175b35ce83cc298c692))
* Real-time player customization, and landscape mode and mini-player improvements ([4f92cf3](https://github.com/oneulddu/Retrine/commit/4f92cf30a52cde5168acb821a63f193544b6b040))
* Removed causes of unnecessary re-executions in the harness receipt cache ([f9eff61](https://github.com/oneulddu/Retrine/commit/f9eff6185e54bb9d4884e927c4fcb5bb85e28886))
* Improved home refresh, restart stability, and shader pack importing ([93157bc](https://github.com/oneulddu/Retrine/commit/93157bc395db2a5b614191f045f5ff00a2c22f02))

### Performance

* Optimized background overlapping search, artist pre-processing, and reduced repetitive like traversals. ([#338](https://github.com/oneulddu/Retrine/issues/338)) ([b5fb0c4](https://github.com/oneulddu/Retrine/commit/b5fb0c4d3a3b54ae014c102efd0db856f8563bd3))

## [1.0.5-beta.3](https://github.com/oneulddu/Retrine/compare/v1.0.5-beta.2...v1.0.5-beta.3) (2026-12-25)


### Fixes

* CD 위 움직이는 커버 설명을 명확히 하고 상태 로그 추가 ([65315e7](https://github.com/oneulddu/Retrine/commit/65315e7bd23b6922720078d89e6220e27fac4b77))
* 가로 플레이어 셰이더의 터치 영역과 저장 상태 수정 ([84f82a0](https://github.com/oneulddu/Retrine/commit/84f82a002e9b9990e5c60352b10829767bdaea8a))
* 가로 플레이어·앱 룩·플레이어 스타일·앱 회전 추가 ([dcfa81f](https://github.com/oneulddu/Retrine/commit/dcfa81f461f9c70093d30f939dbcaf17761b5d3f))
* 가로 플레이어의 가사 PiP와 재시작 표시 보완 ([4bbaec5](https://github.com/oneulddu/Retrine/commit/4bbaec53050b27bc285809d0a9fb87024e30bef6))
* 겹쳐 뜬 화면 뒤에서 로고 효과가 다시 도는 문제 수정 ([8a25671](https://github.com/oneulddu/Retrine/commit/8a256713b613d5d11ebca73baf0c6342b2780ef3))
* 노래방 악기 볼륨·듀엣·Combined 모델과 무대 이식 ([1d82a31](https://github.com/oneulddu/Retrine/commit/1d82a31a66d3b8d4596448c1463e9f54992c0b5c))
* 목록 스크롤 때 잰 행 높이를 전부 다시 계산하던 문제 수정 ([#347](https://github.com/oneulddu/Retrine/issues/347)) ([4b13c01](https://github.com/oneulddu/Retrine/commit/4b13c010c26e61b97187ae84fef811a191e025c3))
* 무대 공연장 이름 잘림과 노래방 문구 수정 ([e2bac45](https://github.com/oneulddu/Retrine/commit/e2bac450d618235ab98d6567057ea6d7a927c122))
* 설정 화면·비디오 PiP·SponsorBlock 제보 이식 ([bf8f0e2](https://github.com/oneulddu/Retrine/commit/bf8f0e2c7c893a5b57c6e284d365b50b47f982d8))
* 실기기에서 아티스트 로고 효과가 그려지지 않던 문제 수정 ([6e6f2b1](https://github.com/oneulddu/Retrine/commit/6e6f2b1e1e9fd3b654cf062b829efbceb678e746))
* 아티스트 로고 효과와 헤더 스타일 추가 ([b72a5cb](https://github.com/oneulddu/Retrine/commit/b72a5cb69d0cbb236e6df23bedcb366731518d12))
* 아티스트 프로필·전체 발매작 로딩 지연과 불필요한 재탐색 완화 ([#347](https://github.com/oneulddu/Retrine/issues/347)) ([38637d7](https://github.com/oneulddu/Retrine/commit/38637d7ed8303644092beabc5a5a42269c0c8707))
* 앨범 CD 연출과 앨범·플레이리스트 헤더 스타일 추가 ([39d0dc9](https://github.com/oneulddu/Retrine/commit/39d0dc93134b74333f7e14946bd5136dfec06ca6))
* 앨범 행 줄바꿈 반복 계산으로 멈추던 문제 수정 ([#347](https://github.com/oneulddu/Retrine/issues/347)) ([3c28224](https://github.com/oneulddu/Retrine/commit/3c28224eb01c5f0c4b6e71a88a70461aef19c94f))
* 앨범·팟캐스트·좋아요·검색 페이지 디자인 이식 ([539f51e](https://github.com/oneulddu/Retrine/commit/539f51e80c6e7e9eab8d756a35379088236ff696))
* 앱 룩과 테마 사용 시 아트워크 글자색 미복원 수정 ([#354](https://github.com/oneulddu/Retrine/issues/354)) ([62649f5](https://github.com/oneulddu/Retrine/commit/62649f564f6fc631bfe088a7cae36c04a1964ce2))
* 잠금화면 가사에 포스터·레코드·채팅 스타일 추가 ([30baad1](https://github.com/oneulddu/Retrine/commit/30baad130db9a37cdf226aa6d561b6fa2dddbb69))
* 재설계 앨범 트랙 아티스트 줄바꿈 점프와 재생 수 지연 완화 ([#347](https://github.com/oneulddu/Retrine/issues/347)) ([85db781](https://github.com/oneulddu/Retrine/commit/85db781a5ac267f1f21f7dfe04b24e2d6466d84b))
* 재설계 플레이어 대기열 버튼 터치 영역을 44pt 글리프 기준으로 확장 ([#351](https://github.com/oneulddu/Retrine/issues/351)) ([424ee0a](https://github.com/oneulddu/Retrine/commit/424ee0a5e955bf4f8e550131cf21c0236ce66488))
* 탭바 다층 셰이더와 가사 세부 조절 추가 ([cb59734](https://github.com/oneulddu/Retrine/commit/cb597346db9ccd084a4a629ce9db2df713bf159b))
* 탭바 셰이더의 캡슐 모서리와 Liquid beads 표시 수정 ([1100677](https://github.com/oneulddu/Retrine/commit/1100677ffaece6692588ed989034e5cb24d9e84f))
* 테마 사용 시 탭 전환과 뒤로 가기가 느려지던 문제 수정 ([#347](https://github.com/oneulddu/Retrine/issues/347)) ([dcef64d](https://github.com/oneulddu/Retrine/commit/dcef64dbda4c8a49594ae00581f7fbbcb8f1d0ee))
* 플레이어 입체 곡 전환과 드래그 모핑 고도화 ([008186b](https://github.com/oneulddu/Retrine/commit/008186b8cb71703dff6e857d5778d1d62c6e2950))
* 플레이어 진입 시 행 밖 제목 오프셋으로 제목이 사라지던 문제 수정 ([#356](https://github.com/oneulddu/Retrine/issues/356)) ([de31c04](https://github.com/oneulddu/Retrine/commit/de31c046057859da3c8fe627c67e2f465d7d8423))

<!-- en -->
**English**

### Fixes

* Clarified animated CD cover description and added status logs ([65315e7](https://github.com/oneulddu/Retrine/commit/65315e7bd23b6922720078d89e6220e27fac4b77))
* Fixed touch area and saved state for landscape player shader ([84f82a0](https://github.com/oneulddu/Retrine/commit/84f82a002e9b9990e5c60352b10829767bdaea8a))
* Added landscape player, app look, player styles, and app rotation ([dcfa81f](https://github.com/oneulddu/Retrine/commit/dcfa81f461f9c70093d30f939dbcaf17761b5d3f))
* Improved lyrics PiP and restart indicator in landscape player ([4bbaec5](https://github.com/oneulddu/Retrine/commit/4bbaec53050b27bc285809d0a9fb87024e30bef6))
* Fixed an issue where logo effects replayed behind overlaid screens ([8a25671](https://github.com/oneulddu/Retrine/commit/8a256713b613d5d11ebca73baf0c6342b2780ef3))
* Ported karaoke instrument volume, duet, Combined model, and stage ([1d82a31](https://github.com/oneulddu/Retrine/commit/1d82a31a66d3b8d4596448c1463e9f54992c0b5c))
* Fixed an issue where all measured row heights were recalculated when scrolling a list ([#347](https://github.com/oneulddu/Retrine/issues/347)) ([4b13c01](https://github.com/oneulddu/Retrine/commit/4b13c010c26e61b97187ae84fef811a191e025c3))
* Fixed truncated stage venue names and karaoke text ([e2bac45](https://github.com/oneulddu/Retrine/commit/e2bac450d618235ab98d6567057ea6d7a927c122))
* Ported settings screen, video PiP, and SponsorBlock submissions ([bf8f0e2](https://github.com/oneulddu/Retrine/commit/bf8f0e2c7c893a5b57c6e284d365b50b47f982d8))
* Fixed an issue where artist logo effects failed to render on physical devices ([6e6f2b1](https://github.com/oneulddu/Retrine/commit/6e6f2b1e1e9fd3b654cf062b829efbceb678e746))
* Added artist logo effects and header styles ([b72a5cb](https://github.com/oneulddu/Retrine/commit/b72a5cb69d0cbb236e6df23bedcb366731518d12))
* Mitigated loading delays and unnecessary re-fetching on artist profiles and full releases. ([#347](https://github.com/oneulddu/Retrine/issues/347)) ([38637d7](https://github.com/oneulddu/Retrine/commit/38637d7ed8303644092beabc5a5a42269c0c8707))
* Added album CD effects and album/playlist header styles ([39d0dc9](https://github.com/oneulddu/Retrine/commit/39d0dc93134b74333f7e14946bd5136dfec06ca6))
* Fixed freezes caused by repeated line wrap calculations in album rows. ([#347](https://github.com/oneulddu/Retrine/issues/347)) ([3c28224](https://github.com/oneulddu/Retrine/commit/3c28224eb01c5f0c4b6e71a88a70461aef19c94f))
* Ported design for album, podcast, likes, and search pages ([539f51e](https://github.com/oneulddu/Retrine/commit/539f51e80c6e7e9eab8d756a35379088236ff696))
* Fixed artwork text color not restoring when using App Look and themes. ([#354](https://github.com/oneulddu/Retrine/issues/354)) ([62649f5](https://github.com/oneulddu/Retrine/commit/62649f564f6fc631bfe088a7cae36c04a1964ce2))
* Added poster, record, and chat styles to lock screen lyrics ([30baad1](https://github.com/oneulddu/Retrine/commit/30baad130db9a37cdf226aa6d561b6fa2dddbb69))
* Reduced artist line wrap jumping and play count delays on redesigned album tracks. ([#347](https://github.com/oneulddu/Retrine/issues/347)) ([85db781](https://github.com/oneulddu/Retrine/commit/85db781a5ac267f1f21f7dfe04b24e2d6466d84b))
* Expanded the touch target of the redesigned player queue button based on a 44pt glyph. ([#351](https://github.com/oneulddu/Retrine/issues/351)) ([424ee0a](https://github.com/oneulddu/Retrine/commit/424ee0a5e955bf4f8e550131cf21c0236ce66488))
* Added multi-layer tab bar shaders and fine adjustments for lyrics. ([cb59734](https://github.com/oneulddu/Retrine/commit/cb597346db9ccd084a4a629ce9db2df713bf159b))
* Fixed capsule corner and Liquid beads rendering in tab bar shaders. ([1100677](https://github.com/oneulddu/Retrine/commit/1100677ffaece6692588ed989034e5cb24d9e84f))
* Fixed an issue where tab switching and navigating back were slow when using a theme ([#347](https://github.com/oneulddu/Retrine/issues/347)) ([dcef64d](https://github.com/oneulddu/Retrine/commit/dcef64dbda4c8a49594ae00581f7fbbcb8f1d0ee))
* Enhanced player 3D track transitions and drag morphing ([008186b](https://github.com/oneulddu/Retrine/commit/008186b8cb71703dff6e857d5778d1d62c6e2950))
* Fixed an issue where the title disappeared due to an out-of-row title offset upon entering the player. ([#356](https://github.com/oneulddu/Retrine/issues/356)) ([de31c04](https://github.com/oneulddu/Retrine/commit/de31c046057859da3c8fe627c67e2f465d7d8423))

## [1.0.5-beta.2](https://github.com/oneulddu/Retrine/compare/v1.0.5-beta.1...v1.0.5-beta.2) (2026-12-24)


### Fixes

* %orig 뒤 조건 누락으로 터치 영역 확장이 빠지는 문제 수정 ([#337](https://github.com/oneulddu/Retrine/issues/337)) ([3aea70b](https://github.com/oneulddu/Retrine/commit/3aea70b8541ba56093f9776ab74e023bb825a883))
* AMLL 가사 소스·가려진 단어 복원 추가 및 후리가나 보완 ([851664d](https://github.com/oneulddu/Retrine/commit/851664dd618145677d23361c27e35886464bc56a))
* DJ 음성 렌더 처리를 업스트림 동작으로 되돌림 ([adf366f](https://github.com/oneulddu/Retrine/commit/adf366faf197a1e8f0d92db0bc7caa34548ad762))
* iPad 커버 옆 배치 해제 직후 플레이리스트 설명 잘림 수정 ([#332](https://github.com/oneulddu/Retrine/issues/332)) ([5608c99](https://github.com/oneulddu/Retrine/commit/5608c99b3360b15e7fe72e9c0bb63f1a371f37e0))
* iPad 커버 옆 플레이리스트 설명이 일찍 잘리던 문제 수정 ([961f8db](https://github.com/oneulddu/Retrine/commit/961f8db61693bd71f7eed71862db55b3317af453))
* iPad 플레이어 열기 멈춤과 재설계 페이지·가사 폭 수정 ([4f2597a](https://github.com/oneulddu/Retrine/commit/4f2597a646a943ea3835f355bb58b3a7b9a7a219))
* **lyrics:** AI Thinking 수준 및 응답 타임아웃 설정 추가 ([#323](https://github.com/oneulddu/Retrine/issues/323)) ([14b0d9c](https://github.com/oneulddu/Retrine/commit/14b0d9c0eb193132afabff312e02f916aeacd982))
* Mod 설정 링크 섹션에 Discord·Telegram 항목 추가 ([e607b94](https://github.com/oneulddu/Retrine/commit/e607b94c4891998efd568b7cb5b2b721148dcae4))
* Retrine DJ 재생 때 DJ 화면이 뜨지 않던 문제 수정 ([f507f98](https://github.com/oneulddu/Retrine/commit/f507f98b89fe346f8aba1c76612d53098211baca))
* Spoof Premium에서 남은 업셀 3종과 광고 스캔 끄기 ([c148c1a](https://github.com/oneulddu/Retrine/commit/c148c1a78a6c25b1b8aba1a913833553aa66943c))
* Spotify 9.2.10 호환성·홈·좋아요·통계·구형 iOS 보완 ([4d231fa](https://github.com/oneulddu/Retrine/commit/4d231fa41ecffa1b5694f2462acf6b0bff1c9bc4))
* What's New 시트와 업데이트 페이지에 커뮤니티 링크 추가 ([1785331](https://github.com/oneulddu/Retrine/commit/178533192ee2d944e4816cfc04181f5bae86b38d))
* 가사 기본 크기를 30pt로 복원하고 크기 설정을 pt 단위로 통일 ([3f5b78a](https://github.com/oneulddu/Retrine/commit/3f5b78a9232c19736f79b95de19ea5cbed2ab230))
* 같은 앨범 연속 재생 시 잠금 화면 아트워크 식별자 충돌 수정 ([#336](https://github.com/oneulddu/Retrine/issues/336)) ([f00d408](https://github.com/oneulddu/Retrine/commit/f00d4088fa1c26cf801975cd6e7a929207b2df06))
* 기기에서 만드는 Retrine DJ 업스트림 이식 ([862d016](https://github.com/oneulddu/Retrine/commit/862d016de6bcd5f8c458cbf28fa2fd693bcb8d34))
* 단일 트랙 내보내기 실패 시 원인 오류 메시지 전달 ([#338](https://github.com/oneulddu/Retrine/issues/338)) ([0d52246](https://github.com/oneulddu/Retrine/commit/0d522466af1352fa522cb0707ed74a0b10df50bd))
* 릴리스 뒤로 스와이프 시 상단 좌측 버튼 위치 유지 ([#336](https://github.com/oneulddu/Retrine/issues/336)) ([cd92b16](https://github.com/oneulddu/Retrine/commit/cd92b1679f2260ff9727ee5784693c9d315d8e56))
* 메뉴 순서 편집 시 섹션 이동 후 행이 겹쳐 멈추는 현상 수정 ([#338](https://github.com/oneulddu/Retrine/issues/338)) ([cfa35a1](https://github.com/oneulddu/Retrine/commit/cfa35a1306da4a9572d704c06f28cb0b08607152))
* 모든 곡 메뉴에서 한 곡만 차단하는 항목 추가 ([a2fc51d](https://github.com/oneulddu/Retrine/commit/a2fc51db6cc54eced7a07b7d75f4b03e8bc00bbd))
* 무손실 파일 사용 중에도 음질 배지 표시 유지 ([a7316ca](https://github.com/oneulddu/Retrine/commit/a7316ca0baa9d73e0cec108d2b67eb2b46cb5855)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 배경음 믹스와 팟캐스트 무음 구간 줄이기 추가 ([6d46e5a](https://github.com/oneulddu/Retrine/commit/6d46e5a741b6d047f54bf050976ac0e83d353378)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 보조 가사 및 윤곽선 스타일 완료 채움 유지 ([#338](https://github.com/oneulddu/Retrine/issues/338)) ([1fe5857](https://github.com/oneulddu/Retrine/commit/1fe585779b77a55948af68082945fc6af86737e2))
* 수록 발매작 보기 헤더·푸터 텍스트 화면 잘림 수정 ([#287](https://github.com/oneulddu/Retrine/issues/287)) ([960d6f2](https://github.com/oneulddu/Retrine/commit/960d6f2405f8a042ced3c78df5bc2b9e8a10d0bb))
* 시작 페이지로 연 탭을 재설계 탭 바에도 강조 ([570a64f](https://github.com/oneulddu/Retrine/commit/570a64fabc949eb192b3bfd18afb2732badbf711)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 시작 페이지와 탭·커버 제스처 동작 설정 추가 ([6a5c316](https://github.com/oneulddu/Retrine/commit/6a5c316792716daf8f62e164feecbc314234379a)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 시트 메뉴 추가 항목의 아이콘이 처음에 파랗게 보이던 문제 수정 ([#338](https://github.com/oneulddu/Retrine/issues/338)) ([390b9ed](https://github.com/oneulddu/Retrine/commit/390b9ed169c26cd66edbd69c7a54db30008321e2))
* 실시간 오디오·DSP·셰이더·TTML·취침 타이머·다운로드 결함 수정 ([c6b2877](https://github.com/oneulddu/Retrine/commit/c6b28772b504d94df9b2cc2624a5d9b647530e32))
* 아티스트 기본·전체 발매작 길게 누르기 편집 메뉴 추가 ([#288](https://github.com/oneulddu/Retrine/issues/288)) ([fc5cd3d](https://github.com/oneulddu/Retrine/commit/fc5cd3d17996464d951ce948009d7bfb61df9770))
* 아티스트 디스코그래피 검색 겹침·메뉴·참여 앨범 수정 ([#292](https://github.com/oneulddu/Retrine/issues/292)) ([fbb753e](https://github.com/oneulddu/Retrine/commit/fbb753e32528c10fe25674fe19dbd88e813cfe13))
* 아티스트 디스코그래피 로컬 파일·발매작 연결 추가 ([#288](https://github.com/oneulddu/Retrine/issues/288)) ([32573f4](https://github.com/oneulddu/Retrine/commit/32573f429dd982f91edac81cc9def7c0ce751314))
* 아티스트 페이지 진입 시 선택 로고 즉시 표시 ([#334](https://github.com/oneulddu/Retrine/issues/334)) ([d667f49](https://github.com/oneulddu/Retrine/commit/d667f499685eeb4752140a53c9f61b3826562c57))
* 아티스트 프로필 최초 진입 시 기본 인기 발매작 노출 방지 ([#327](https://github.com/oneulddu/Retrine/issues/327)) ([25affbb](https://github.com/oneulddu/Retrine/commit/25affbbe6baa33a9293a28d9e305d48aee6018fd))
* 아티스트·앨범·플레이리스트 UI 결함 4건 수정 ([ed96fb2](https://github.com/oneulddu/Retrine/commit/ed96fb204d394971eed28a864a2c7c232d117f95))
* 앨범으로만 받은 곡의 개별 등록 방지 ([#338](https://github.com/oneulddu/Retrine/issues/338)) ([6489981](https://github.com/oneulddu/Retrine/commit/6489981e2138284ea6388857a2c12672a7d9efdd))
* 앨범이 보관 중인 곡의 내보내기 복구 ([#338](https://github.com/oneulddu/Retrine/issues/338)) ([59d0391](https://github.com/oneulddu/Retrine/commit/59d039180254d419ade667ad84fc2659329cf639))
* 앱 설정·진단·내비바·시트 결함 12건 수정 ([de95bc7](https://github.com/oneulddu/Retrine/commit/de95bc79711b0baf2bb3365ae845824785fa2d37))
* 오디오 출력 기기 아이콘 사용 시 내장 스피커에 AirPlay 표시 ([#320](https://github.com/oneulddu/Retrine/issues/320)) ([627d0cc](https://github.com/oneulddu/Retrine/commit/627d0cc77e037348c216354adb5576dafae5e932))
* 오프라인 가사 설정 해제 시 앱 종료 수정 ([#286](https://github.com/oneulddu/Retrine/issues/286)) ([5e2b61d](https://github.com/oneulddu/Retrine/commit/5e2b61da27fb99e0a635f6b6d0a7a538e4cdf79f))
* 오프라인 컴패니언 지연 로드 시 재탐색 누락 수정 ([#331](https://github.com/oneulddu/Retrine/issues/331)) ([05528bb](https://github.com/oneulddu/Retrine/commit/05528bb5d617969ae1859e244b6c93ba11393ab7))
* 잠금화면 가사 전환 시 비동기 프리뷰 공백·커버 깜빡임 방지 ([dcdd8ce](https://github.com/oneulddu/Retrine/commit/dcdd8ce819713d5679a94b30161e3995ebc42f6e))
* 재설계 앨범 고채도 배경 대비 저하 수정 ([#329](https://github.com/oneulddu/Retrine/issues/329)) ([2668bbd](https://github.com/oneulddu/Retrine/commit/2668bbd65462131fea17b2f11f883f1c8de4dc02))
* 재설계 앨범 긴 곡명·재생 수 과도한 줄바꿈 수정 ([#329](https://github.com/oneulddu/Retrine/issues/329)) ([651c4cd](https://github.com/oneulddu/Retrine/commit/651c4cd0cc58ff07d6e09ca13c2c5d7cdf4908e9))
* 재설계 앨범·플레이리스트 아트워크 배경 상하단 어두움 완화 ([#335](https://github.com/oneulddu/Retrine/issues/335)) ([ab56a38](https://github.com/oneulddu/Retrine/commit/ab56a38223b148c373a181dbdefeb5cda4e79405))
* 재설계 장르·분위기 라이브 라디오 탐색·재생 추가 ([#312](https://github.com/oneulddu/Retrine/issues/312)) ([b0c85a4](https://github.com/oneulddu/Retrine/commit/b0c85a4d46a2bf8313309b66bbd68db8c95a16e1))
* 재설계 플레이어 전면 커버 전환 깜빡임·기본 커버 노출 수정 ([#328](https://github.com/oneulddu/Retrine/issues/328)) ([7ff5054](https://github.com/oneulddu/Retrine/commit/7ff5054d5b6d5a28d98766ca6a4f1305b09c055e))
* 재설계 하단 탭 바·미니 플레이어 전환 애니메이션 완화 ([#311](https://github.com/oneulddu/Retrine/issues/311)) ([3dbf1d5](https://github.com/oneulddu/Retrine/commit/3dbf1d5912454471353b75c2ec13c75bfea15f4b))
* 재설계 화면에서 DJ 제목이 손잡이와 겹치지 않게 수정 ([0416d91](https://github.com/oneulddu/Retrine/commit/0416d91a7d959237654dde607709908c99120a11))
* 차단한 곡의 아티스트에 앨범명이 섞이지 않게 수정 ([b90c45d](https://github.com/oneulddu/Retrine/commit/b90c45d6543f602fb6fab4b0676be59dda5f1cf1)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 커버 URL 차이 및 제목 표기 변형 앨범 중복 병합 ([#336](https://github.com/oneulddu/Retrine/issues/336)) ([69d0436](https://github.com/oneulddu/Retrine/commit/69d043694e690544525a69c708d9496be6215605))
* 탭 동작 설정 캐시를 제스처 모듈 안으로 이동 ([66889e0](https://github.com/oneulddu/Retrine/commit/66889e0763f00527b087d224cc27a097138ba894)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 트랙 발매 목록 중복 제거 및 싱글 탐색 보완 ([#336](https://github.com/oneulddu/Retrine/issues/336)) ([20443b8](https://github.com/oneulddu/Retrine/commit/20443b896df5b90d5572d24cdbe64b6ad283d49a))
* 팔로잉 발매 진입 깜빡임·스크롤 초기화·2줄 아티스트 떨림 수정 ([#301](https://github.com/oneulddu/Retrine/issues/301)) ([1c83769](https://github.com/oneulddu/Retrine/commit/1c8376927a8af5c6573ef8a934d6ec847bf31ff0))
* 플레이어 기기 아이콘이 대기열 아이콘 위에 겹치던 문제 수정 ([f02eec9](https://github.com/oneulddu/Retrine/commit/f02eec9337b138538e007b9015c78e936eba5075))
* 하네스 주석 오탐·템플릿 클론·호스트 선실행·영수증 캐시 구현 ([4bdac5a](https://github.com/oneulddu/Retrine/commit/4bdac5a909bd15d53fa458bf20a12c57ba174b56))
* 하네스 추가 커밋이 전체 하네스를 고르던 문제 수정 ([9018466](https://github.com/oneulddu/Retrine/commit/90184668683af9fe17caa9f6457836878a05455c))
* 행을 고른 직후 ⋯를 다시 누르면 메뉴가 먹통이 되던 문제 수정 ([bec2ab1](https://github.com/oneulddu/Retrine/commit/bec2ab1fb5aeaad5037683f598e615cb284333f2))
* 호스트 전용 하네스 묶음이 1슬롯만 쓰도록 수정 ([3675dad](https://github.com/oneulddu/Retrine/commit/3675dad39a947825bca50bdd45f1f3fbf5b9446d))
* 홈 팔로잉 복원 시 숨김 셀 잔존 수정 ([76cf029](https://github.com/oneulddu/Retrine/commit/76cf029b953f4bff5a96d94904e5e10cc2ac5dc5))
* 홈 팔로잉 연타 중복 마운트·배경 테두리·로딩 지연 개선 ([#333](https://github.com/oneulddu/Retrine/issues/333)) ([a75c1df](https://github.com/oneulddu/Retrine/commit/a75c1dffdbca83ce4a4001ad97354fe3d8b52453))
* 홈 화면 모양 OFF 시 위로 스크롤 최상단 점프 수정 ([#325](https://github.com/oneulddu/Retrine/issues/325)) ([4832518](https://github.com/oneulddu/Retrine/commit/483251871fa747284bbfae06bdb3a2f9117df1bb))


### Performance

* 대형 좋아요 라이브러리 메인 스레드 점유 완화 ([#286](https://github.com/oneulddu/Retrine/issues/286)) ([bd94cf6](https://github.com/oneulddu/Retrine/commit/bd94cf69a0c5ac6279388e7bf03d8488b02c8bb8))

<!-- en -->
**English**

### Fixes

* Fixed an issue where touch area expansion was omitted due to a missing condition after %orig ([#337](https://github.com/oneulddu/Retrine/issues/337)) ([3aea70b](https://github.com/oneulddu/Retrine/commit/3aea70b8541ba56093f9776ab74e023bb825a883))
* Added AMLL lyric source and masked word restoration; improved furigana ([851664d](https://github.com/oneulddu/Retrine/commit/851664dd618145677d23361c27e35886464bc56a))
* Revert DJ voice rendering to upstream behavior ([adf366f](https://github.com/oneulddu/Retrine/commit/adf366faf197a1e8f0d92db0bc7caa34548ad762))
* Fixed playlist description truncation immediately after disabling side-by-side cover layout on iPad ([#332](https://github.com/oneulddu/Retrine/issues/332)) ([5608c99](https://github.com/oneulddu/Retrine/commit/5608c99b3360b15e7fe72e9c0bb63f1a371f37e0))
* Fixed playlist descriptions cutting off prematurely next to the cover on iPad ([961f8db](https://github.com/oneulddu/Retrine/commit/961f8db61693bd71f7eed71862db55b3317af453))
* Fixed iPad player freeze on open, and adjusted redesigned page and lyrics widths ([4f2597a](https://github.com/oneulddu/Retrine/commit/4f2597a646a943ea3835f355bb58b3a7b9a7a219))
* **lyrics:** Added AI Thinking level and response timeout settings ([#323](https://github.com/oneulddu/Retrine/issues/323)) ([14b0d9c](https://github.com/oneulddu/Retrine/commit/14b0d9c0eb193132afabff312e02f916aeacd982))
* Added Discord and Telegram to the Mod Settings links section ([e607b94](https://github.com/oneulddu/Retrine/commit/e607b94c4891998efd568b7cb5b2b721148dcae4))
* Fix DJ screen not appearing during Retrine DJ playback ([f507f98](https://github.com/oneulddu/Retrine/commit/f507f98b89fe346f8aba1c76612d53098211baca))
* Disabled 3 remaining upsells and ad scanning in Spoof Premium ([c148c1a](https://github.com/oneulddu/Retrine/commit/c148c1a78a6c25b1b8aba1a913833553aa66943c))
* Spotify 9.2.10 compatibility, Home, Likes, stats, and older iOS improvements ([4d231fa](https://github.com/oneulddu/Retrine/commit/4d231fa41ecffa1b5694f2462acf6b0bff1c9bc4))
* Added community links to the What's New sheet and update page. ([1785331](https://github.com/oneulddu/Retrine/commit/178533192ee2d944e4816cfc04181f5bae86b38d))
* Restored default lyrics size to 30pt and standardized size settings to pt units ([3f5b78a](https://github.com/oneulddu/Retrine/commit/3f5b78a9232c19736f79b95de19ea5cbed2ab230))
* Fixed a lock screen artwork identifier conflict when playing the same album consecutively. ([#336](https://github.com/oneulddu/Retrine/issues/336)) ([f00d408](https://github.com/oneulddu/Retrine/commit/f00d4088fa1c26cf801975cd6e7a929207b2df06))
* Port on-device Retrine DJ generation upstream ([862d016](https://github.com/oneulddu/Retrine/commit/862d016de6bcd5f8c458cbf28fa2fd693bcb8d34))
* Provides error messages detailing the cause when single-track export fails ([#338](https://github.com/oneulddu/Retrine/issues/338)) ([0d52246](https://github.com/oneulddu/Retrine/commit/0d522466af1352fa522cb0707ed74a0b10df50bd))
* Maintains the top-left button position when swiping back on a release ([#336](https://github.com/oneulddu/Retrine/issues/336)) ([cd92b16](https://github.com/oneulddu/Retrine/commit/cd92b1679f2260ff9727ee5784693c9d315d8e56))
* Fixed an issue where rows overlapped and froze after moving a section while editing menu order. ([#338](https://github.com/oneulddu/Retrine/issues/338)) ([cfa35a1](https://github.com/oneulddu/Retrine/commit/cfa35a1306da4a9572d704c06f28cb0b08607152))
* Added an option to block a single song from the All Songs menu ([a2fc51d](https://github.com/oneulddu/Retrine/commit/a2fc51db6cc54eced7a07b7d75f4b03e8bc00bbd))
* Preserved the audio quality badge display when playing lossless files ([a7316ca](https://github.com/oneulddu/Retrine/commit/a7316ca0baa9d73e0cec108d2b67eb2b46cb5855)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Added background audio mixing and podcast silence trimming ([6d46e5a](https://github.com/oneulddu/Retrine/commit/6d46e5a741b6d047f54bf050976ac0e83d353378)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Retain completed fill for secondary lyrics and outline styles ([#338](https://github.com/oneulddu/Retrine/issues/338)) ([1fe5857](https://github.com/oneulddu/Retrine/commit/1fe585779b77a55948af68082945fc6af86737e2))
* Fixed header and footer text clipping in the Included Releases view ([#287](https://github.com/oneulddu/Retrine/issues/287)) ([960d6f2](https://github.com/oneulddu/Retrine/commit/960d6f2405f8a042ced3c78df5bc2b9e8a10d0bb))
* Highlighted tabs opened to the start page in the redesigned tab bar ([570a64f](https://github.com/oneulddu/Retrine/commit/570a64fabc949eb192b3bfd18afb2732badbf711)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Added gesture action settings for the start page, tabs, and covers ([6a5c316](https://github.com/oneulddu/Retrine/commit/6a5c316792716daf8f62e164feecbc314234379a)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Fixed an issue where the icon for the sheet menu add item initially appeared blue. ([#338](https://github.com/oneulddu/Retrine/issues/338)) ([390b9ed](https://github.com/oneulddu/Retrine/commit/390b9ed169c26cd66edbd69c7a54db30008321e2))
* Fixed bugs in real-time audio, DSP, shaders, TTML, sleep timer, and downloads ([c6b2877](https://github.com/oneulddu/Retrine/commit/c6b28772b504d94df9b2cc2624a5d9b647530e32))
* Added long-press edit menu for artist default and all releases. ([#288](https://github.com/oneulddu/Retrine/issues/288)) ([fc5cd3d](https://github.com/oneulddu/Retrine/commit/fc5cd3d17996464d951ce948009d7bfb61df9770))
* Fixed artist discography search overlap, menu, and featured albums ([#292](https://github.com/oneulddu/Retrine/issues/292)) ([fbb753e](https://github.com/oneulddu/Retrine/commit/fbb753e32528c10fe25674fe19dbd88e813cfe13))
* Added linking between local files and releases in artist discography ([#288](https://github.com/oneulddu/Retrine/issues/288)) ([32573f4](https://github.com/oneulddu/Retrine/commit/32573f429dd982f91edac81cc9def7c0ce751314))
* Immediately display the selected logo upon entering the artist page ([#334](https://github.com/oneulddu/Retrine/issues/334)) ([d667f49](https://github.com/oneulddu/Retrine/commit/d667f499685eeb4752140a53c9f61b3826562c57))
* Prevented default popular releases from displaying upon initial entry to an artist profile. ([#327](https://github.com/oneulddu/Retrine/issues/327)) ([25affbb](https://github.com/oneulddu/Retrine/commit/25affbbe6baa33a9293a28d9e305d48aee6018fd))
* Fixed 4 UI glitches in Artist, Album, and Playlist views ([ed96fb2](https://github.com/oneulddu/Retrine/commit/ed96fb204d394971eed28a864a2c7c232d117f95))
* Prevent individual registration of tracks received only as an album ([#338](https://github.com/oneulddu/Retrine/issues/338)) ([6489981](https://github.com/oneulddu/Retrine/commit/6489981e2138284ea6388857a2c12672a7d9efdd))
* Restore export of tracks stored in albums ([#338](https://github.com/oneulddu/Retrine/issues/338)) ([59d0391](https://github.com/oneulddu/Retrine/commit/59d039180254d419ade667ad84fc2659329cf639))
* Fixed 12 bugs across app settings, diagnostics, navigation bar, and sheets ([de95bc7](https://github.com/oneulddu/Retrine/commit/de95bc79711b0baf2bb3365ae845824785fa2d37))
* Shows AirPlay for built-in speakers when using the audio output device icon ([#320](https://github.com/oneulddu/Retrine/issues/320)) ([627d0cc](https://github.com/oneulddu/Retrine/commit/627d0cc77e037348c216354adb5576dafae5e932))
* Fixed an app crash when disabling offline lyrics ([#286](https://github.com/oneulddu/Retrine/issues/286)) ([5e2b61d](https://github.com/oneulddu/Retrine/commit/5e2b61da27fb99e0a635f6b6d0a7a538e4cdf79f))
* Fixed missing rediscovery when lazy loading offline companions ([#331](https://github.com/oneulddu/Retrine/issues/331)) ([05528bb](https://github.com/oneulddu/Retrine/commit/05528bb5d617969ae1859e244b6c93ba11393ab7))
* Prevented blank async previews and cover flickering when switching lock screen lyrics ([dcdd8ce](https://github.com/oneulddu/Retrine/commit/dcdd8ce819713d5679a94b30161e3995ebc42f6e))
* Fixed low contrast on high-saturation backgrounds in redesigned albums ([#329](https://github.com/oneulddu/Retrine/issues/329)) ([2668bbd](https://github.com/oneulddu/Retrine/commit/2668bbd65462131fea17b2f11f883f1c8de4dc02))
* Fixed excessive line breaks for long track titles and play counts in redesigned albums ([#329](https://github.com/oneulddu/Retrine/issues/329)) ([651c4cd](https://github.com/oneulddu/Retrine/commit/651c4cd0cc58ff07d6e09ca13c2c5d7cdf4908e9))
* Reduced top and bottom darkening on redesigned album and playlist artwork backgrounds ([#335](https://github.com/oneulddu/Retrine/issues/335)) ([ab56a38](https://github.com/oneulddu/Retrine/commit/ab56a38223b148c373a181dbdefeb5cda4e79405))
* Added browsing and playback for redesigned genre and mood live radio. ([#312](https://github.com/oneulddu/Retrine/issues/312)) ([b0c85a4](https://github.com/oneulddu/Retrine/commit/b0c85a4d46a2bf8313309b66bbd68db8c95a16e1))
* Fixed front cover transition flickering and default cover exposure in the redesigned player ([#328](https://github.com/oneulddu/Retrine/issues/328)) ([7ff5054](https://github.com/oneulddu/Retrine/commit/7ff5054d5b6d5a28d98766ca6a4f1305b09c055e))
* Smoothed transition animations for the redesigned bottom tab bar and mini-player ([#311](https://github.com/oneulddu/Retrine/issues/311)) ([3dbf1d5](https://github.com/oneulddu/Retrine/commit/3dbf1d5912454471353b75c2ec13c75bfea15f4b))
* Prevent DJ title from overlapping the handle on redesigned screens ([0416d91](https://github.com/oneulddu/Retrine/commit/0416d91a7d959237654dde607709908c99120a11))
* Fixed album titles mixing into artist names for blocked songs ([b90c45d](https://github.com/oneulddu/Retrine/commit/b90c45d6543f602fb6fab4b0676be59dda5f1cf1)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Merge duplicate albums with cover URL differences and title variations ([#336](https://github.com/oneulddu/Retrine/issues/336)) ([69d0436](https://github.com/oneulddu/Retrine/commit/69d043694e690544525a69c708d9496be6215605))
* Moved the tab action settings cache into the gesture module ([66889e0](https://github.com/oneulddu/Retrine/commit/66889e0763f00527b087d224cc27a097138ba894)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Deduplicate track releases and improve single discovery ([#336](https://github.com/oneulddu/Retrine/issues/336)) ([20443b8](https://github.com/oneulddu/Retrine/commit/20443b896df5b90d5572d24cdbe64b6ad283d49a))
* Fixed flickering, scroll reset, and two-line artist jitter when entering Following Releases ([#301](https://github.com/oneulddu/Retrine/issues/301)) ([1c83769](https://github.com/oneulddu/Retrine/commit/1c8376927a8af5c6573ef8a934d6ec847bf31ff0))
* Fixed the player device icon overlapping the queue icon ([f02eec9](https://github.com/oneulddu/Retrine/commit/f02eec9337b138538e007b9015c78e936eba5075))
* Resolved harness comment false positives; implemented template cloning, host pre-execution, and receipt caching. ([4bdac5a](https://github.com/oneulddu/Retrine/commit/4bdac5a909bd15d53fa458bf20a12c57ba174b56))
* Fixed an issue where adding a harness commit selected all harnesses. ([9018466](https://github.com/oneulddu/Retrine/commit/90184668683af9fe17caa9f6457836878a05455c))
* Fixed the menu becoming unresponsive when tapping ⋯ right after selecting a row ([bec2ab1](https://github.com/oneulddu/Retrine/commit/bec2ab1fb5aeaad5037683f598e615cb284333f2))
* Fixed the host-only harness bundle to only use 1 slot. ([3675dad](https://github.com/oneulddu/Retrine/commit/3675dad39a947825bca50bdd45f1f3fbf5b9446d))
* Fixed hidden cells remaining when restoring Home Following ([76cf029](https://github.com/oneulddu/Retrine/commit/76cf029b953f4bff5a96d94904e5e10cc2ac5dc5))
* Improved Home Following rapid-tap duplicate mounting, background borders, and loading delays ([#333](https://github.com/oneulddu/Retrine/issues/333)) ([a75c1df](https://github.com/oneulddu/Retrine/commit/a75c1dffdbca83ce4a4001ad97354fe3d8b52453))
* Fixed an issue where scrolling up jumped to the top when Home screen shape was turned off. ([#325](https://github.com/oneulddu/Retrine/issues/325)) ([4832518](https://github.com/oneulddu/Retrine/commit/483251871fa747284bbfae06bdb3a2f9117df1bb))

### Performance

* Reduced main thread blocking for large Liked libraries ([#286](https://github.com/oneulddu/Retrine/issues/286)) ([bd94cf6](https://github.com/oneulddu/Retrine/commit/bd94cf69a0c5ac6279388e7bf03d8488b02c8bb8))

## [1.0.5-beta.1](https://github.com/oneulddu/Retrine/compare/v1.0.4...v1.0.5-beta.1) (2026-12-23)


### Fixes

* 가로 가사 화면에 모든 참여 아티스트 표시 ([#284](https://github.com/oneulddu/Retrine/issues/284)) ([45bb174](https://github.com/oneulddu/Retrine/commit/45bb174fe23b8cbc631e932991f3d8962ac1ce9d))
* 가사 세로 회전 버튼과 가로 커스텀 버튼 추가 ([#284](https://github.com/oneulddu/Retrine/issues/284)) ([f2f3200](https://github.com/oneulddu/Retrine/commit/f2f3200dc0f35fedf169af5622009173c1a0fe01))
* 검색 중 아티스트 발매작 순서 이동이 전체 선반 기준을 유지하도록 수정 ([#301](https://github.com/oneulddu/Retrine/issues/301)) ([647acfc](https://github.com/oneulddu/Retrine/commit/647acfcfee3e3e0b892cecd7c88dcf3651d77afc))
* 곡 메뉴 시트 푸터 재할당 루프 및 외부 리로드 높이 흔들림 수정 ([#315](https://github.com/oneulddu/Retrine/issues/315)) ([d9a018f](https://github.com/oneulddu/Retrine/commit/d9a018fa8ef6bfda25a347e30f218f3b4493062f))
* 곡 메뉴에서 같은 녹음의 발매작 모아 보기 추가 ([#287](https://github.com/oneulddu/Retrine/issues/287)) ([d545196](https://github.com/oneulddu/Retrine/commit/d545196bb04f7c6a2cfdd7b62b097b49d41dff8d))
* 곡 제목·아티스트명 색상 개별 설정 추가 ([#304](https://github.com/oneulddu/Retrine/issues/304)) ([b8868aa](https://github.com/oneulddu/Retrine/commit/b8868aa70cb1973feaea029dc8657701b0370874))
* 뮤직비디오 이전·다음 곡 이동 및 수동 화면 회전 버튼 추가 ([#284](https://github.com/oneulddu/Retrine/issues/284)) ([bb2f7a9](https://github.com/oneulddu/Retrine/commit/bb2f7a96b461a8f54cb3b5baa65c55ce951f87f1))
* 미니 플레이어 진행률 막대 숨기기 설정 추가 ([#277](https://github.com/oneulddu/Retrine/issues/277)) ([f92dc69](https://github.com/oneulddu/Retrine/commit/f92dc69823d085bd77a1fa5f4aa11d2d2c212eb9))
* 미니플레이어 멀티터치 끌어올리기 시 중간 상태 고정 수정 ([#315](https://github.com/oneulddu/Retrine/issues/315)) ([51c6c2a](https://github.com/oneulddu/Retrine/commit/51c6c2a8bab33d59cc93213b5b1615c376359a9c))
* 사용자 지정 뮤직비디오 PiP 재생 및 전체 화면 복귀 지원 ([#284](https://github.com/oneulddu/Retrine/issues/284)) ([f8f80f0](https://github.com/oneulddu/Retrine/commit/f8f80f0b4423a45d0efc4b40b0737af88fa65f6e))
* 색상 설정이 고른 색 그대로 보이도록 정리 ([#304](https://github.com/oneulddu/Retrine/issues/304)) ([e66f1ce](https://github.com/oneulddu/Retrine/commit/e66f1ce69cf94756373bb5cd695e7fd2ac11cf3c))
* 숨긴 메뉴 행에서도 색상 항목 치수 측정 ([#304](https://github.com/oneulddu/Retrine/issues/304)) ([1aa9a9c](https://github.com/oneulddu/Retrine/commit/1aa9a9c20f66926eae3b54f51dc343a5b42d589b))
* 아티스트 디스코그래피 검색 및 다중 선택 숨김 추가 ([#292](https://github.com/oneulddu/Retrine/issues/292)) ([05c70b9](https://github.com/oneulddu/Retrine/commit/05c70b9f46321f8c5b1e03601760564b48c9d530))
* 아티스트 디스코그래피 수록곡·피처링 양방향 검색 추가 ([#292](https://github.com/oneulddu/Retrine/issues/292)) ([38ad465](https://github.com/oneulddu/Retrine/commit/38ad465629ee9cb6cd737f309e5182c74985a976))
* 아티스트 발매일·유형(믹스테이프)·순서 커스텀 추가 ([#288](https://github.com/oneulddu/Retrine/issues/288)) ([9a901e6](https://github.com/oneulddu/Retrine/commit/9a901e6169770c450a1f797c89ab391a1e3cf94a))
* 아티스트·홈 팔로잉 피처링 발매작 표시 추가 ([#301](https://github.com/oneulddu/Retrine/issues/301)) ([f1a7206](https://github.com/oneulddu/Retrine/commit/f1a7206438c7b40854c15673ebda8a5127def4d3))
* 애니메이션 커버에도 AutoMix 아트워크 전환 적용 ([#277](https://github.com/oneulddu/Retrine/issues/277)) ([87db9b8](https://github.com/oneulddu/Retrine/commit/87db9b842321ff8d4093c740b4ae7724e792c311))
* 앨범 검색 버튼·정렬 및 앨범·플레이리스트 다중 선택 추가 ([#282](https://github.com/oneulddu/Retrine/issues/282)) ([4f9007d](https://github.com/oneulddu/Retrine/commit/4f9007dad54bcf98c7c5a79363e338edb4dccc37))
* 앨범 다중 선택의 행 조회 호출 형식 맞춤 ([#304](https://github.com/oneulddu/Retrine/issues/304)) ([ac77d60](https://github.com/oneulddu/Retrine/commit/ac77d608645eedc7b75f9f5f4ee700cfb020df1e))
* 앨범 스크롤 행 높이 흔들림 및 하단 바 크기 변동 수정 ([#315](https://github.com/oneulddu/Retrine/issues/315)) ([035837d](https://github.com/oneulddu/Retrine/commit/035837d0cbd4288dc07dc4d7f468fc1806272214))
* 앨범 전체 다운로드 버튼 ⋯ 메뉴 이동 옵션 추가 ([#282](https://github.com/oneulddu/Retrine/issues/282)) ([952f97d](https://github.com/oneulddu/Retrine/commit/952f97d2e1dbbc32221031bd477d535b828dcf83))
* 앨범 제목 폭이 예전 값으로 되돌아가는 문제 수정 ([41500a7](https://github.com/oneulddu/Retrine/commit/41500a73f01a35155253882fada069b2668ddce7))
* 오프라인 다운로드 멤버십 열거를 백그라운드 큐로 분리 ([#286](https://github.com/oneulddu/Retrine/issues/286)) ([9d61a7f](https://github.com/oneulddu/Retrine/commit/9d61a7fdd99197ec86f9838d5101f6ed6f1585f8))
* 일시정지 시 플레이어 커버 축소 설정 추가 및 축소 모션 보정 ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([3ee2652](https://github.com/oneulddu/Retrine/commit/3ee26529fa2f846b9797827631ac7e016b4958ae))
* 재설계 검색 진입·종료 시 검색창 글래스 유실·흰색 깜빡임 수정 ([#313](https://github.com/oneulddu/Retrine/issues/313)) ([978d605](https://github.com/oneulddu/Retrine/commit/978d605263150e1a3f4e78e5c04bba7c32a17f79))
* 재설계 검색 필터 칩 잘림·추가 버튼·하트 정렬 수정 ([#321](https://github.com/oneulddu/Retrine/issues/321)) ([e10cbac](https://github.com/oneulddu/Retrine/commit/e10cbaceabc9dc65b93906b3b44f06c3e3f03661))
* 재설계 앨범 트랙 재생 횟수 누락 및 지연 레이아웃 사라짐 수정 ([#319](https://github.com/oneulddu/Retrine/issues/319)) ([7aabfcf](https://github.com/oneulddu/Retrine/commit/7aabfcf2bbabf5f5b74bec078816bf4c366d7964))
* 재설계 홈에서 팔로잉 바로 열기 및 선택형 버튼 추가 ([#301](https://github.com/oneulddu/Retrine/issues/301)) ([572c397](https://github.com/oneulddu/Retrine/commit/572c3970ea3f6c2a51b699713ce9c1b33b47000d))
* 지연 헤더 마운트 시 고정 버튼 아래 베일 순서 유지 ([f3ad8f9](https://github.com/oneulddu/Retrine/commit/f3ad8f9bb278d3a720861e6bfcff7e3f8da2e950))
* 테마·강조 색상 선택기 스포이드 크래시 및 범위 수정 ([#315](https://github.com/oneulddu/Retrine/issues/315)) ([0e8c6ff](https://github.com/oneulddu/Retrine/commit/0e8c6ff746a770329aab6db9f1ffe793ca866fb3))
* 플레이리스트 메뉴 푸터 레이아웃 반복 재할당 수정 ([#316](https://github.com/oneulddu/Retrine/issues/316)) ([47c4fa3](https://github.com/oneulddu/Retrine/commit/47c4fa331fa183cb0cdf2f2e4b41e55b89086a2e))

<!-- en -->
**English**

### Fixes

* Show all contributing artists on the landscape lyrics screen ([#284](https://github.com/oneulddu/Retrine/issues/284)) ([45bb174](https://github.com/oneulddu/Retrine/commit/45bb174fe23b8cbc631e932991f3d8962ac1ce9d))
* Added lyrics vertical rotation button and horizontal custom button ([#284](https://github.com/oneulddu/Retrine/issues/284)) ([f2f3200](https://github.com/oneulddu/Retrine/commit/f2f3200dc0f35fedf169af5622009173c1a0fe01))
* Fixed reordering artist releases during search to maintain the overall shelf order. ([#301](https://github.com/oneulddu/Retrine/issues/301)) ([647acfc](https://github.com/oneulddu/Retrine/commit/647acfcfee3e3e0b892cecd7c88dcf3651d77afc))
* Fixed song menu sheet footer reallocation loop and external reload height jitter ([#315](https://github.com/oneulddu/Retrine/issues/315)) ([d9a018f](https://github.com/oneulddu/Retrine/commit/d9a018fa8ef6bfda25a347e30f218f3b4493062f))
* Added option to view releases of the same recording in the song menu ([#287](https://github.com/oneulddu/Retrine/issues/287)) ([d545196](https://github.com/oneulddu/Retrine/commit/d545196bb04f7c6a2cfdd7b62b097b49d41dff8d))
* Added individual color settings for song titles and artist names ([#304](https://github.com/oneulddu/Retrine/issues/304)) ([b8868aa](https://github.com/oneulddu/Retrine/commit/b8868aa70cb1973feaea029dc8657701b0370874))
* Added previous/next track and manual screen rotation buttons for music videos ([#284](https://github.com/oneulddu/Retrine/issues/284)) ([bb2f7a9](https://github.com/oneulddu/Retrine/commit/bb2f7a96b461a8f54cb3b5baa65c55ce951f87f1))
* Added a setting to hide the mini player progress bar ([#277](https://github.com/oneulddu/Retrine/issues/277)) ([f92dc69](https://github.com/oneulddu/Retrine/commit/f92dc69823d085bd77a1fa5f4aa11d2d2c212eb9))
* Fixed an issue where the mini player got stuck in an intermediate state when pulling up with multi-touch. ([#315](https://github.com/oneulddu/Retrine/issues/315)) ([51c6c2a](https://github.com/oneulddu/Retrine/commit/51c6c2a8bab33d59cc93213b5b1615c376359a9c))
* Support custom music video PiP playback and returning to full screen ([#284](https://github.com/oneulddu/Retrine/issues/284)) ([f8f80f0](https://github.com/oneulddu/Retrine/commit/f8f80f0b4423a45d0efc4b40b0737af88fa65f6e))
* Adjusted color settings to accurately display the selected color ([#304](https://github.com/oneulddu/Retrine/issues/304)) ([e66f1ce](https://github.com/oneulddu/Retrine/commit/e66f1ce69cf94756373bb5cd695e7fd2ac11cf3c))
* Measured color item dimensions even in hidden menu rows ([#304](https://github.com/oneulddu/Retrine/issues/304)) ([1aa9a9c](https://github.com/oneulddu/Retrine/commit/1aa9a9c20f66926eae3b54f51dc343a5b42d589b))
* Added artist discography search and multi-select hide. ([#292](https://github.com/oneulddu/Retrine/issues/292)) ([05c70b9](https://github.com/oneulddu/Retrine/commit/05c70b9f46321f8c5b1e03601760564b48c9d530))
* Added bidirectional search for artist discography tracks and features ([#292](https://github.com/oneulddu/Retrine/issues/292)) ([38ad465](https://github.com/oneulddu/Retrine/commit/38ad465629ee9cb6cd737f309e5182c74985a976))
* Added customization for artist release date, type (mixtape), and order ([#288](https://github.com/oneulddu/Retrine/issues/288)) ([9a901e6](https://github.com/oneulddu/Retrine/commit/9a901e6169770c450a1f797c89ab391a1e3cf94a))
* Added featured releases for followed artists to the Artist and Home tabs. ([#301](https://github.com/oneulddu/Retrine/issues/301)) ([f1a7206](https://github.com/oneulddu/Retrine/commit/f1a7206438c7b40854c15673ebda8a5127def4d3))
* Applied AutoMix artwork transitions to animated covers as well ([#277](https://github.com/oneulddu/Retrine/issues/277)) ([87db9b8](https://github.com/oneulddu/Retrine/commit/87db9b842321ff8d4093c740b4ae7724e792c311))
* Added album search button, sorting, and multi-select for albums and playlists ([#282](https://github.com/oneulddu/Retrine/issues/282)) ([4f9007d](https://github.com/oneulddu/Retrine/commit/4f9007dad54bcf98c7c5a79363e338edb4dccc37))
* Aligned the row query call format for multi-album selection ([#304](https://github.com/oneulddu/Retrine/issues/304)) ([ac77d60](https://github.com/oneulddu/Retrine/commit/ac77d608645eedc7b75f9f5f4ee700cfb020df1e))
* Fixed album scroll row height jitter and bottom bar resizing. ([#315](https://github.com/oneulddu/Retrine/issues/315)) ([035837d](https://github.com/oneulddu/Retrine/commit/035837d0cbd4288dc07dc4d7f468fc1806272214))
* Added option to move the 'Download All' album button to the ⋯ menu ([#282](https://github.com/oneulddu/Retrine/issues/282)) ([952f97d](https://github.com/oneulddu/Retrine/commit/952f97d2e1dbbc32221031bd477d535b828dcf83))
* Fixed an issue where the album title width reverted to its previous value ([41500a7](https://github.com/oneulddu/Retrine/commit/41500a73f01a35155253882fada069b2668ddce7))
* Moved offline download membership enumeration to a background queue ([#286](https://github.com/oneulddu/Retrine/issues/286)) ([9d61a7f](https://github.com/oneulddu/Retrine/commit/9d61a7fdd99197ec86f9838d5101f6ed6f1585f8))
* Added setting to shrink player cover on pause and refined shrinking animation ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([3ee2652](https://github.com/oneulddu/Retrine/commit/3ee26529fa2f846b9797827631ac7e016b4958ae))
* Fixed missing search bar glass effect and white flickering when entering or exiting the redesigned search. ([#313](https://github.com/oneulddu/Retrine/issues/313)) ([978d605](https://github.com/oneulddu/Retrine/commit/978d605263150e1a3f4e78e5c04bba7c32a17f79))
* Fixed redesigned search filter chip clipping, add button, and heart alignment ([#321](https://github.com/oneulddu/Retrine/issues/321)) ([e10cbac](https://github.com/oneulddu/Retrine/commit/e10cbaceabc9dc65b93906b3b44f06c3e3f03661))
* Fixed missing track play counts and delayed layout disappearing in redesigned albums ([#319](https://github.com/oneulddu/Retrine/issues/319)) ([7aabfcf](https://github.com/oneulddu/Retrine/commit/7aabfcf2bbabf5f5b74bec078816bf4c366d7964))
* Added direct access to Following and selection buttons on the redesigned Home. ([#301](https://github.com/oneulddu/Retrine/issues/301)) ([572c397](https://github.com/oneulddu/Retrine/commit/572c3970ea3f6c2a51b699713ce9c1b33b47000d))
* Maintain veil order under the fixed button on deferred header mount ([f3ad8f9](https://github.com/oneulddu/Retrine/commit/f3ad8f9bb278d3a720861e6bfcff7e3f8da2e950))
* Fixed eyedropper crash and range in theme/accent color pickers ([#315](https://github.com/oneulddu/Retrine/issues/315)) ([0e8c6ff](https://github.com/oneulddu/Retrine/commit/0e8c6ff746a770329aab6db9f1ffe793ca866fb3))
* Fixed repeated reassignment of the playlist menu footer layout ([#316](https://github.com/oneulddu/Retrine/issues/316)) ([47c4fa3](https://github.com/oneulddu/Retrine/commit/47c4fa331fa183cb0cdf2f2e4b41e55b89086a2e))

## [1.0.4](https://github.com/oneulddu/Retrine/compare/v1.0.4-beta.2...v1.0.4) (2026-12-23)


### Features

* add Ukrainian (Українська) ([#305](https://github.com/oneulddu/Retrine/issues/305)) ([44b88c3](https://github.com/oneulddu/Retrine/commit/44b88c392d9ef3bc137af72b118212efbd7e4a6d))


### Fixes

* add Czech (Čeština) ([#300](https://github.com/oneulddu/Retrine/issues/300)) ([56369ae](https://github.com/oneulddu/Retrine/commit/56369aeab5be9ddc68040e1680c745896bed2f35))
* Apple Music 움직이는 아트워크 에디션·등급 쌍 자동 매칭 개선 ([ef56e16](https://github.com/oneulddu/Retrine/commit/ef56e164472ea97dead94291245882adc0e955e1))
* Apple Music 정적 커버 네거티브 캐시 재사용 복구 ([32783f6](https://github.com/oneulddu/Retrine/commit/32783f68830106320534726b9d69d6133b0bf328))
* Gemini 키 거부 오분류 수정 및 AI 서비스 메뉴 구분 ([#308](https://github.com/oneulddu/Retrine/issues/308)) ([85da8ee](https://github.com/oneulddu/Retrine/commit/85da8eeab7bd4af9f718b11a8292c244768b1702))
* NativeDownloads 데이터 보호·복구·재시도·스냅샷 개선 ([a00f4d5](https://github.com/oneulddu/Retrine/commit/a00f4d57fa663c942541c751c7448563f8c83f91))
* PlayerTitle의 NSKVONotifying 동적 서브클래싱 크래시 방어 ([df010fb](https://github.com/oneulddu/Retrine/commit/df010fbc2c5db7b53620a3ca85fa65bce1c06136))
* SpeedPitch 렌더 중 믹서·출력 폐기 타임아웃 및 경합 방지 ([e391bfb](https://github.com/oneulddu/Retrine/commit/e391bfb6715653d877477f45592621bad54c6e85))
* Spotify 9.2.10 누락 클래스 4곳 호환성 대응 ([c445091](https://github.com/oneulddu/Retrine/commit/c4450913ddc50e0fb6934aed308e7ca16150687e))
* Spotify 9.2.10 아티스트 팔로우 버튼 누락 수정 ([f50cc83](https://github.com/oneulddu/Retrine/commit/f50cc83695856fc717f45b222f06c995458b214e))
* WireGuard DNS 기한 경합 및 테스트 정리 경합 수정 ([38ad6b2](https://github.com/oneulddu/Retrine/commit/38ad6b23cf18d8f4cd79942850bd2f05fd7b4c2c))
* WireGuard DNS 패밀리 유예 및 프록시 응답 기한 갱신 ([8b46584](https://github.com/oneulddu/Retrine/commit/8b465847b725c3402c662d7f4105f7739f11a2a3))
* 가사 번역·PiP 드라이버 스레드 안전성 및 공백 응답 처리 개선 ([5e94b29](https://github.com/oneulddu/Retrine/commit/5e94b29538725428e7a82e46832ce250bb37ffaf))
* 감상 통계 저널 보호·가져오기 정렬·리캡 기준·집계 캐시 개선 ([d41a549](https://github.com/oneulddu/Retrine/commit/d41a549a661be075e96030d4063744d28253ba38))
* 검사기·시뮬레이터·기기 스크립트 버그 수정 ([2511a2d](https://github.com/oneulddu/Retrine/commit/2511a2dffcb73636b5069746ec70c321c3def908))
* 계정 전환 맞춤 응답 격리·설정 규칙 인덱싱 및 진단 비동기화 ([05349be](https://github.com/oneulddu/Retrine/commit/05349be5ca5364263197317c652b54d65035343b))
* 네이티브 아티스트 페이지 다국어 섹션 숨김 지원 ([6ce8836](https://github.com/oneulddu/Retrine/commit/6ce8836283ca64e901712c25d71572155182fc3c))
* 네이티브 탭바 비활성 복원·로컬 가사 스크롤·아티스트/DJ 조회 개선 ([79b01cb](https://github.com/oneulddu/Retrine/commit/79b01cb674b58b44b6794084e2a6e1a37a08b5b5))
* 네이티브 탭바 언어 변경 시 기본 탭 별칭 유지 ([52ff168](https://github.com/oneulddu/Retrine/commit/52ff168dc04edeaf9514a202b96677dd21522a0e))
* 라이브 액티비티 재시작 종료·재생 비움 정리·실패 캐시 방지 ([b6136f5](https://github.com/oneulddu/Retrine/commit/b6136f5486057e809b094d13b31082cdd71fd66d))
* 라이트 테마 보관함·플레이어·자동 강조 바 시인성 수정 ([d7aabe2](https://github.com/oneulddu/Retrine/commit/d7aabe25de98522881be5226882e84987e71ea4a))
* 로컬 파일·가사 보호 데이터·SYLT·캐시 및 비동기 스캔 개선 ([527bbce](https://github.com/oneulddu/Retrine/commit/527bbcec8b6d3661cca2f512695e54afd6c3fe6e))
* 무손실 품질 저하·복원·캡처 길이·태그 캐시 스래싱 수정 ([d40f390](https://github.com/oneulddu/Retrine/commit/d40f3901be71734a4233d0e08ce675b9152fe408))
* 버그 리포트 녹화 중지 경합과 메타데이터 덮어쓰기 수정 ([5234ca0](https://github.com/oneulddu/Retrine/commit/5234ca048e66a4bb5b20966569c525ccf29aade5))
* 번역 저장소 준비 경로·임시 파일 정리 및 용량 집계 개선 ([623901a](https://github.com/oneulddu/Retrine/commit/623901a8aa27ebfe2846dca02a638ebef9d11742))
* 사용자 Circular Std 폰트 적용을 막던 과도한 필터 완화 ([b6ab8a1](https://github.com/oneulddu/Retrine/commit/b6ab8a1274257210d65cd41088b7e34d337bdc69))
* 설정 백업 허용 목록에 누락된 재생·화면 설정 9종 추가 ([3cb74d6](https://github.com/oneulddu/Retrine/commit/3cb74d61b1faa2b85e1b4fa97119afdc359cd683))
* 설정 행 여백 복원·로컬 파일 비동기 집계·검색 재구축 최적화 ([9708851](https://github.com/oneulddu/Retrine/commit/9708851eca9d7fd5c05fca77bce93e48d0b976bc))
* 셰이더 폰트 수명·오류 복구와 모션 저장소 분리·지연 삭제 ([83579df](https://github.com/oneulddu/Retrine/commit/83579df8c3ffe81001ff19de58c9267f9fc9af3a))
* 시스템 폰트 굵기 전달 및 커스텀 폰트 원자적 교체·수명 보호 ([343d255](https://github.com/oneulddu/Retrine/commit/343d25596ff06c82197feae0d57ce138e00f7a94))
* 싱 워밍업 오류 수명·탐색 동기화·모델 전환·해제 순서 수정 ([2bad3cd](https://github.com/oneulddu/Retrine/commit/2bad3cdfbe37a91d566b5c3ed6a5948c60e0363f))
* 아티스트 좋아요 곡 진입 시 검색창 지연 표시 수정 ([#298](https://github.com/oneulddu/Retrine/issues/298)) ([4903b16](https://github.com/oneulddu/Retrine/commit/4903b16758b42569df72ae3b5128248e64bb2007))
* 앱 언어 변경 시 기본 탭바 사용자 배치·설정 유지 ([9146a71](https://github.com/oneulddu/Retrine/commit/9146a717c961bee556a68653cbfbff99c5ae0687))
* 오디오 효과 DDC 상한·비유한 격리·재시작·저음 스무딩 수정 ([b595443](https://github.com/oneulddu/Retrine/commit/b595443ae7dfb9625dc5a05c4edca53f4fc28106))
* 오토믹스 탐색 재시작 확인 전 전환 계획 동기 갱신 ([cb65502](https://github.com/oneulddu/Retrine/commit/cb65502e48e576610b0e2b83254d9fff9eddc131))
* 외부 프록시 초기 세션 복구 안내 및 설정 비동기 스냅샷 적용 ([132dbcf](https://github.com/oneulddu/Retrine/commit/132dbcfebaf07a052aabae3822814d8e3608557e))
* 음악 햅틱 인터럽션·유예 만료 복구 및 머리 제스처 종료 무효화 ([d7ee474](https://github.com/oneulddu/Retrine/commit/d7ee474eab9dc7b8b0be1d75de03706b9345a01d))
* 일괄 번역 중 선택적 Spotify 실패 시 세션 유지 ([ef3d23a](https://github.com/oneulddu/Retrine/commit/ef3d23a61d198b7b1ec47d00209c4d01659b0276))
* 자동 강조 색상이 어두운 커버에서 회색으로 바래는 문제 수정 ([#307](https://github.com/oneulddu/Retrine/issues/307)) ([2114926](https://github.com/oneulddu/Retrine/commit/21149264898b35a08ae41281801350575c4636b6))
* 재설계 가사 긴 단어 줄바꿈 및 발광 연속성 수정 ([#302](https://github.com/oneulddu/Retrine/issues/302)) ([aaea14c](https://github.com/oneulddu/Retrine/commit/aaea14c9d9bc6b4e1030f3bd7c8278ae5dc6dfe0))
* 재설계 가사 탐색 종료·백킹 투명도·중복 재계산 개선 ([1780146](https://github.com/oneulddu/Retrine/commit/17801468cbb316a2f3b4021bf42090811773e8e2))
* 재설계 가사 탭 하이라이트 끄기 설정 추가 ([8334898](https://github.com/oneulddu/Retrine/commit/83348985dfa81ed2fd91dd155660d39f8f4cc09d))
* 재설계 빠른 곡 전환 시 앨범 커버 겹침·지연·공백 수정 ([#295](https://github.com/oneulddu/Retrine/issues/295)) ([3891d42](https://github.com/oneulddu/Retrine/commit/3891d426cc8db739446b27ed7b53423c55e9208f))
* 재설계 아티스트 히어로 조기 블러·페이드 수정 ([#306](https://github.com/oneulddu/Retrine/issues/306)) ([342afa5](https://github.com/oneulddu/Retrine/commit/342afa5dcf384c237f978923ab30bc9030102ffb))
* 재설계 앨범 긴 트랙 제목·아티스트 줄바꿈 및 행 높이 확장 ([#303](https://github.com/oneulddu/Retrine/issues/303)) ([0fcbcc0](https://github.com/oneulddu/Retrine/commit/0fcbcc0b45d477c8de63d63a81623a04b9b504a4))
* 재설계 앨범 아티스트명과 재생 수 겹침 수정 ([#303](https://github.com/oneulddu/Retrine/issues/303)) ([890d124](https://github.com/oneulddu/Retrine/commit/890d124874a890971d94577220a3ec0afad9540c))
* 재설계 첫 재생 바 확장 시 회색 바 분리 표시 수정 ([#299](https://github.com/oneulddu/Retrine/issues/299)) ([d8da539](https://github.com/oneulddu/Retrine/commit/d8da539d722f5b71dcb92ce67b269d5ddeff12d8))
* 재설계 키트·테마 전환·프레스·옵저버·캐싱 개선 ([a749fb0](https://github.com/oneulddu/Retrine/commit/a749fb06dfecc40b8409947a7919fc78315d632f))
* 재설계 플레이리스트 정렬·믹스 메뉴 RTL 정렬 수정 ([1e709b2](https://github.com/oneulddu/Retrine/commit/1e709b208fdee0d4af147d317bf6c38bc7a14c9c))
* 재설계 플레이어 가로모드·볼륨·커버강조·커넥트·비주얼라이저 개선 ([3a0cf4a](https://github.com/oneulddu/Retrine/commit/3a0cf4af5e1f77b22cca36959a50a66499745920))
* 재설계 플레이어 모프 커버리지·타이틀·푸터 스캔 개선 ([7f03249](https://github.com/oneulddu/Retrine/commit/7f03249d3e120ff9bab7146320c145a48048e764))
* 재설계 플레이어 큐·검색·공유 카드·iPad 복원 개선 ([6ae35b9](https://github.com/oneulddu/Retrine/commit/6ae35b9c34df415a72b0a07b67ecf590d0d9d743))
* 재설계 홈 상단 스크롤 시 탭 바 튐·반복 반전 수정 ([#294](https://github.com/oneulddu/Retrine/issues/294)) ([458147f](https://github.com/oneulddu/Retrine/commit/458147fc425a6031076563a0a826af6b4bb43ffe))
* 재설계 홈 스크롤 시 상단 점프 및 높이 튐 수정 ([#296](https://github.com/oneulddu/Retrine/issues/296)) ([b51c002](https://github.com/oneulddu/Retrine/commit/b51c0023c1b563758a05b23bebe13915da053726))
* 커스텀 배경의 검색 상위 결과 카드 색상 수정 ([#297](https://github.com/oneulddu/Retrine/issues/297)) ([c854400](https://github.com/oneulddu/Retrine/commit/c85440069d47a9d07151b08757fa2df4c58e9f65))
* 커스텀 배경의 아티스트 카드·히어로·홈 단축 타일 색상 수정 ([#297](https://github.com/oneulddu/Retrine/issues/297)) ([8840ef3](https://github.com/oneulddu/Retrine/commit/8840ef3978c7a3e9bf0e79940eccdb6086c09e1b))
* 커스텀 영상 탐색 보정·아티스트 락 분리·폴더 커버 빈 상태 단축 ([e367216](https://github.com/oneulddu/Retrine/commit/e367216cd7f5e1d8a956028c44cf5c71804223cc))
* 컨텍스트 메뉴 시트 요청 실패 시 무효 항목 제거 ([7e8106c](https://github.com/oneulddu/Retrine/commit/7e8106cd424656c5fe44156ace3ba0182af76c5d))
* 키보드 볼륨 조절 후 오프스크린 MPVolumeView 유휴 분리 ([754b970](https://github.com/oneulddu/Retrine/commit/754b9709ab6cff9e9b3c403bf8b406777945f811))
* 페이지 줌 델리게이트 프록시 순환 재귀 및 크래시 방지 ([3444abf](https://github.com/oneulddu/Retrine/commit/3444abf92a409c798120761fb8488d0d5037e945))
* 플레이어 상태 동기화·중첩 발행·oEmbed 검증 및 URI 캐시 ([796895f](https://github.com/oneulddu/Retrine/commit/796895f5e428c07a16599bd6f08f5f14fff7a991))
* 플레이어 정적 에디션의 움직이는 아트워크 형제 검색 보완 ([71580d3](https://github.com/oneulddu/Retrine/commit/71580d3d822e54c3b14c66a20095b5ef919b6f57))
* 피드 광고 필터에서 promo/promotion 중복 surface 마커 제거 ([6efd31a](https://github.com/oneulddu/Retrine/commit/6efd31a5f589ce0fd997a74641c3a41d27c32a20))
* 하네스 순환 참조 및 호환되지 않는 포인터 경고 수정 ([daf1fd3](https://github.com/oneulddu/Retrine/commit/daf1fd3a8acf6bc3347c97b56e0fd0527bc3cd70))
* 홈 스크롤 시 상태바 위 빈 글래스 캡슐 잔존 수정 ([cb7ad51](https://github.com/oneulddu/Retrine/commit/cb7ad51420ed3b67fdcd93b3a6b092ed448e7d1b))
* 화면 전환 중 분리된 헤더의 축약 제목 초기화 방지 ([130f6f6](https://github.com/oneulddu/Retrine/commit/130f6f6e76cc80c98274d8db16c4dcfa13b3ed05))
* 확장 공유 데이터 디코딩·앱 그룹 서명 매칭·가사 브레이크 수정 ([de72545](https://github.com/oneulddu/Retrine/commit/de72545284f15185418a035c626e5c4e3f819baf))


### Performance

* NativeDownloads 페이로드 내보내기 중복 복사 제거 ([e5d34a2](https://github.com/oneulddu/Retrine/commit/e5d34a23f52f746e647ce376949ac4f17bbc4530))
* 가사 정상 구간·Sing 대기 프레임률 적응형 완화 ([a68754d](https://github.com/oneulddu/Retrine/commit/a68754daacee020ce63d52d16272e410b84f24e6))
* 내보내기 미디어 복호화 배치 처리와 프리뷰 캐시 ([330d585](https://github.com/oneulddu/Retrine/commit/330d585edcc2c692aedbdcfc7c450be3f2f489ec))
* 스펙트럼 리샘플링 벡터화 및 오디오 타이머 최적화 ([3d2e9a7](https://github.com/oneulddu/Retrine/commit/3d2e9a78c261ea802de503d9511595bddbca236d))
* 요금제 라벨·좋아요 선택·재생 수 저장·탭 아이콘 탐색 최적화 ([d280ee6](https://github.com/oneulddu/Retrine/commit/d280ee62aed1f2820cb2fa17b93f402157522737))
* 재설계 검색 행 분류와 보관함 정렬 컨트롤 탐색 축소 ([4970eb7](https://github.com/oneulddu/Retrine/commit/4970eb7560c0c036e630e7e81c9838cff7b40ca4))
* 재설계 아티스트 아트워크·인기 트랙 뷰 탐색 축소 ([3438e37](https://github.com/oneulddu/Retrine/commit/3438e371053857b67f1bdd9bcf64f49bc80546f7))
* 재설계 앨범 트랙 셀 증거 수집을 단일 순회로 통합 ([e218317](https://github.com/oneulddu/Retrine/commit/e218317a7c37b3c137f04ae3cf509e1c6d6586ff))
* 재설계 플레이리스트 헤더·행 중복 탐색 및 변환 제거 ([777b9aa](https://github.com/oneulddu/Retrine/commit/777b9aafc38bfaccdeb5210fb898f3bd25f0a4e1))
* 플레이어 진행 막대·모션·비주얼라이저 프레임률 최적화 ([a2b4cb0](https://github.com/oneulddu/Retrine/commit/a2b4cb03acf295fdfd0a6932dc0618abbce5234a))
* 하네스 계획기 디렉터리·임포트 스냅샷 캐싱 추가 ([e035693](https://github.com/oneulddu/Retrine/commit/e0356931eb4db9c4880bf7b3ae3068ef57f09a5b))

<!-- en -->
**English**

### Features

* Add Ukrainian (Українська) ([#305](https://github.com/oneulddu/Retrine/issues/305)) ([44b88c3](https://github.com/oneulddu/Retrine/commit/44b88c392d9ef3bc137af72b118212efbd7e4a6d))

### Fixes

* Add Czech (Čeština) ([#300](https://github.com/oneulddu/Retrine/issues/300)) ([56369ae](https://github.com/oneulddu/Retrine/commit/56369aeab5be9ddc68040e1680c745896bed2f35))
* Improved auto-matching for Apple Music motion artwork edition and rating pairs ([ef56e16](https://github.com/oneulddu/Retrine/commit/ef56e164472ea97dead94291245882adc0e955e1))
* Restore Apple Music static cover negative cache reuse ([32783f6](https://github.com/oneulddu/Retrine/commit/32783f68830106320534726b9d69d6133b0bf328))
* Fixed misclassification of Gemini key rejection and separated AI service menus ([#308](https://github.com/oneulddu/Retrine/issues/308)) ([85da8ee](https://github.com/oneulddu/Retrine/commit/85da8eeab7bd4af9f718b11a8292c244768b1702))
* Improved NativeDownloads data protection, recovery, retries, and snapshots ([a00f4d5](https://github.com/oneulddu/Retrine/commit/a00f4d57fa663c942541c751c7448563f8c83f91))
* Prevented crashes from NSKVONotifying dynamic subclassing in PlayerTitle ([df010fb](https://github.com/oneulddu/Retrine/commit/df010fbc2c5db7b53620a3ca85fa65bce1c06136))
* Prevented timeouts and race conditions during mixer and output disposal while rendering SpeedPitch ([e391bfb](https://github.com/oneulddu/Retrine/commit/e391bfb6715653d877477f45592621bad54c6e85))
* Compatibility support for 4 missing classes in Spotify 9.2.10 ([c445091](https://github.com/oneulddu/Retrine/commit/c4450913ddc50e0fb6934aed308e7ca16150687e))
* Fixed missing artist follow button in Spotify 9.2.10 ([f50cc83](https://github.com/oneulddu/Retrine/commit/f50cc83695856fc717f45b222f06c995458b214e))
* Fix WireGuard DNS deadline race and test cleanup race ([38ad6b2](https://github.com/oneulddu/Retrine/commit/38ad6b23cf18d8f4cd79942850bd2f05fd7b4c2c))
* WireGuard DNS family grace period and updated proxy response timeout ([8b46584](https://github.com/oneulddu/Retrine/commit/8b465847b725c3402c662d7f4105f7739f11a2a3))
* Improved thread safety and empty response handling for lyrics translation and the PiP driver ([5e94b29](https://github.com/oneulddu/Retrine/commit/5e94b29538725428e7a82e46832ce250bb37ffaf))
* Improved listening statistics journal protection, import sorting, recap criteria, and aggregation caching ([d41a549](https://github.com/oneulddu/Retrine/commit/d41a549a661be075e96030d4063744d28253ba38))
* Fixed bugs in checker, simulator, and device scripts ([2511a2d](https://github.com/oneulddu/Retrine/commit/2511a2dffcb73636b5069746ec70c321c3def908))
* Isolated custom responses on account switching, indexed configuration rules, and made diagnostics asynchronous ([05349be](https://github.com/oneulddu/Retrine/commit/05349be5ca5364263197317c652b54d65035343b))
* Added support for hiding multilingual sections on native artist pages ([6ce8836](https://github.com/oneulddu/Retrine/commit/6ce8836283ca64e901712c25d71572155182fc3c))
* Restored native tab bar inactive state, improved local lyrics scrolling, and improved artist/DJ lookup ([79b01cb](https://github.com/oneulddu/Retrine/commit/79b01cb674b58b44b6794084e2a6e1a37a08b5b5))
* Preserved default tab aliases when changing native tab bar language ([52ff168](https://github.com/oneulddu/Retrine/commit/52ff168dc04edeaf9514a202b96677dd21522a0e))
* Live Activity restart termination, playback clearing cleanup, and failure cache prevention ([b6136f5](https://github.com/oneulddu/Retrine/commit/b6136f5486057e809b094d13b31082cdd71fd66d))
* Fixed light theme visibility for the library, player, and auto highlight bar ([d7aabe2](https://github.com/oneulddu/Retrine/commit/d7aabe25de98522881be5226882e84987e71ea4a))
* Improved local files, protected lyrics data, SYLT, caching, and asynchronous scanning ([527bbce](https://github.com/oneulddu/Retrine/commit/527bbcec8b6d3661cca2f512695e54afd6c3fe6e))
* Fixed lossless quality degradation, restoration, capture length, and tag cache thrashing. ([d40f390](https://github.com/oneulddu/Retrine/commit/d40f3901be71734a4233d0e08ce675b9152fe408))
* Fixed bug report recording stop race conditions and metadata overwriting ([5234ca0](https://github.com/oneulddu/Retrine/commit/5234ca048e66a4bb5b20966569c525ccf29aade5))
* Improved translation repository staging paths, temporary file cleanup, and size calculation ([623901a](https://github.com/oneulddu/Retrine/commit/623901a8aa27ebfe2846dca02a638ebef9d11742))
* Relaxed excessive filtering that prevented applying the user Circular Std font ([b6ab8a1](https://github.com/oneulddu/Retrine/commit/b6ab8a1274257210d65cd41088b7e34d337bdc69))
* Added 9 missing playback and display settings to the settings backup allowlist ([3cb74d6](https://github.com/oneulddu/Retrine/commit/3cb74d61b1faa2b85e1b4fa97119afdc359cd683))
* Restored settings row margins, asynchronous local file aggregation, and search rebuild optimization ([9708851](https://github.com/oneulddu/Retrine/commit/9708851eca9d7fd5c05fca77bce93e48d0b976bc))
* Shader font lifetime and error recovery, motion storage separation, and deferred deletion ([83579df](https://github.com/oneulddu/Retrine/commit/83579df8c3ffe81001ff19de58c9267f9fc9af3a))
* System font weight propagation, along with custom font atomic replacement and lifetime protection ([343d255](https://github.com/oneulddu/Retrine/commit/343d25596ff06c82197feae0d57ce138e00f7a94))
* Fixed Sing warmup error lifetime, seek synchronization, model switching, and release order. ([2bad3cd](https://github.com/oneulddu/Retrine/commit/2bad3cdfbe37a91d566b5c3ed6a5948c60e0363f))
* Fixed delayed display of the search bar when entering an artist's liked songs. ([#298](https://github.com/oneulddu/Retrine/issues/298)) ([4903b16](https://github.com/oneulddu/Retrine/commit/4903b16758b42569df72ae3b5128248e64bb2007))
* Preserve custom tab bar layout and settings when changing app language ([9146a71](https://github.com/oneulddu/Retrine/commit/9146a717c961bee556a68653cbfbff99c5ae0687))
* Fixed audio effect DDC upper limit, non-finite isolation, restart, and bass smoothing. ([b595443](https://github.com/oneulddu/Retrine/commit/b595443ae7dfb9625dc5a05c4edca53f4fc28106))
* Synchronously update transition plan before confirming automix seek restart. ([cb65502](https://github.com/oneulddu/Retrine/commit/cb65502e48e576610b0e2b83254d9fff9eddc131))
* Added external proxy initial session recovery guidance and applied asynchronous configuration snapshots ([132dbcf](https://github.com/oneulddu/Retrine/commit/132dbcfebaf07a052aabae3822814d8e3608557e))
* Music haptic interruption, grace expiration recovery, and head gesture termination invalidation ([d7ee474](https://github.com/oneulddu/Retrine/commit/d7ee474eab9dc7b8b0be1d75de03706b9345a01d))
* Maintain session on optional Spotify failures during batch translation ([ef3d23a](https://github.com/oneulddu/Retrine/commit/ef3d23a61d198b7b1ec47d00209c4d01659b0276))
* Fixed an issue where the auto accent color faded to gray on dark covers. ([#307](https://github.com/oneulddu/Retrine/issues/307)) ([2114926](https://github.com/oneulddu/Retrine/commit/21149264898b35a08ae41281801350575c4636b6))
* Fixed long word wrapping and glow continuity in redesigned lyrics ([#302](https://github.com/oneulddu/Retrine/issues/302)) ([aaea14c](https://github.com/oneulddu/Retrine/commit/aaea14c9d9bc6b4e1030f3bd7c8278ae5dc6dfe0))
* Improved redesigned lyrics search exit, backing opacity, and redundant recalculation ([1780146](https://github.com/oneulddu/Retrine/commit/17801468cbb316a2f3b4021bf42090811773e8e2))
* Added a setting to disable highlighting in the redesigned lyrics tab ([8334898](https://github.com/oneulddu/Retrine/commit/83348985dfa81ed2fd91dd155660d39f8f4cc09d))
* Fixed album cover overlap, delay, and blank space during rapid track switching in the redesign ([#295](https://github.com/oneulddu/Retrine/issues/295)) ([3891d42](https://github.com/oneulddu/Retrine/commit/3891d426cc8db739446b27ed7b53423c55e9208f))
* Fixed premature blur and fade on the redesigned artist hero ([#306](https://github.com/oneulddu/Retrine/issues/306)) ([342afa5](https://github.com/oneulddu/Retrine/commit/342afa5dcf384c237f978923ab30bc9030102ffb))
* Added line wrapping and expanded row height for long track titles and artists in redesigned albums ([#303](https://github.com/oneulddu/Retrine/issues/303)) ([0fcbcc0](https://github.com/oneulddu/Retrine/commit/0fcbcc0b45d477c8de63d63a81623a04b9b504a4))
* Fixed overlapping album artist name and play count in the redesign ([#303](https://github.com/oneulddu/Retrine/issues/303)) ([890d124](https://github.com/oneulddu/Retrine/commit/890d124874a890971d94577220a3ec0afad9540c))
* Fixed the gray bar displaying detached upon the first playback bar expansion in the redesign ([#299](https://github.com/oneulddu/Retrine/issues/299)) ([d8da539](https://github.com/oneulddu/Retrine/commit/d8da539d722f5b71dcb92ce67b269d5ddeff12d8))
* Redesign kit, theme switching, press, observer, and caching improvements ([a749fb0](https://github.com/oneulddu/Retrine/commit/a749fb06dfecc40b8409947a7919fc78315d632f))
* Fix RTL alignment in redesigned playlist sort and mix menus ([1e709b2](https://github.com/oneulddu/Retrine/commit/1e709b208fdee0d4af147d317bf6c38bc7a14c9c))
* Redesigned player with improvements to landscape mode, volume, cover art emphasis, Connect, and visualizer. ([3a0cf4a](https://github.com/oneulddu/Retrine/commit/3a0cf4af5e1f77b22cca36959a50a66499745920))
* Improved scanning for redesigned player morph coverage, title, and footer. ([7f03249](https://github.com/oneulddu/Retrine/commit/7f03249d3e120ff9bab7146320c145a48048e764))
* Redesigned player queue, search, share cards, and improved iPad restoration ([6ae35b9](https://github.com/oneulddu/Retrine/commit/6ae35b9c34df415a72b0a07b67ecf590d0d9d743))
* Fixed tab bar bouncing and repeated inversion when scrolling at the top of the redesigned Home. ([#294](https://github.com/oneulddu/Retrine/issues/294)) ([458147f](https://github.com/oneulddu/Retrine/commit/458147fc425a6031076563a0a826af6b4bb43ffe))
* Fixed jumping to the top and height bouncing when scrolling on the redesigned Home. ([#296](https://github.com/oneulddu/Retrine/issues/296)) ([b51c002](https://github.com/oneulddu/Retrine/commit/b51c0023c1b563758a05b23bebe13915da053726))
* Fixed the color of top search result cards on custom backgrounds ([#297](https://github.com/oneulddu/Retrine/issues/297)) ([c854400](https://github.com/oneulddu/Retrine/commit/c85440069d47a9d07151b08757fa2df4c58e9f65))
* Fixed colors of artist cards, hero, and home shortcut tiles on custom backgrounds ([#297](https://github.com/oneulddu/Retrine/issues/297)) ([8840ef3](https://github.com/oneulddu/Retrine/commit/8840ef3978c7a3e9bf0e79940eccdb6086c09e1b))
* Custom video seek correction, artist lock separation, and shortened folder cover empty state ([e367216](https://github.com/oneulddu/Retrine/commit/e367216cd7f5e1d8a956028c44cf5c71804223cc))
* Remove invalid items when context menu sheet requests fail ([7e8106c](https://github.com/oneulddu/Retrine/commit/7e8106cd424656c5fe44156ace3ba0182af76c5d))
* Detach idle off-screen MPVolumeView after keyboard volume adjustment ([754b970](https://github.com/oneulddu/Retrine/commit/754b9709ab6cff9e9b3c403bf8b406777945f811))
* Prevented cyclic recursion and crashes in the page zoom delegate proxy ([3444abf](https://github.com/oneulddu/Retrine/commit/3444abf92a409c798120761fb8488d0d5037e945))
* Player state synchronization, nested publishing, oEmbed validation, and URI caching ([796895f](https://github.com/oneulddu/Retrine/commit/796895f5e428c07a16599bd6f08f5f14fff7a991))
* Improved animated artwork sibling search in the static player edition ([71580d3](https://github.com/oneulddu/Retrine/commit/71580d3d822e54c3b14c66a20095b5ef919b6f57))
* Remove duplicate promo/promotion surface markers in feed ad filter ([6efd31a](https://github.com/oneulddu/Retrine/commit/6efd31a5f589ce0fd997a74641c3a41d27c32a20))
* Fixed harness circular reference and incompatible pointer warnings ([daf1fd3](https://github.com/oneulddu/Retrine/commit/daf1fd3a8acf6bc3347c97b56e0fd0527bc3cd70))
* Fixed an issue where an empty glass capsule remained over the status bar when scrolling the home screen. ([cb7ad51](https://github.com/oneulddu/Retrine/commit/cb7ad51420ed3b67fdcd93b3a6b092ed448e7d1b))
* Prevent detached header abbreviated titles from resetting during screen transitions ([130f6f6](https://github.com/oneulddu/Retrine/commit/130f6f6e76cc80c98274d8db16c4dcfa13b3ed05))
* Fixed share extension data decoding, App Group signature matching, and lyrics line breaks ([de72545](https://github.com/oneulddu/Retrine/commit/de72545284f15185418a035c626e5c4e3f819baf))

### Performance

* Remove duplicate copying when exporting NativeDownloads payload ([e5d34a2](https://github.com/oneulddu/Retrine/commit/e5d34a23f52f746e647ce376949ac4f17bbc4530))
* Adaptive frame rate relaxation for standard lyrics and Sing standby ([a68754d](https://github.com/oneulddu/Retrine/commit/a68754daacee020ce63d52d16272e410b84f24e6))
* Batch processing for export media decryption and preview caching ([330d585](https://github.com/oneulddu/Retrine/commit/330d585edcc2c692aedbdcfc7c450be3f2f489ec))
* Vectorize spectrum resampling and optimize audio timer ([3d2e9a7](https://github.com/oneulddu/Retrine/commit/3d2e9a78c261ea802de503d9511595bddbca236d))
* Optimized plan labels, like selections, play count saving, and tab icon navigation ([d280ee6](https://github.com/oneulddu/Retrine/commit/d280ee62aed1f2820cb2fa17b93f402157522737))
* Redesign search row categorization and collapse library sort control navigation ([4970eb7](https://github.com/oneulddu/Retrine/commit/4970eb7560c0c036e630e7e81c9838cff7b40ca4))
* Reduce view traversals in redesigned artist artwork and top tracks ([3438e37](https://github.com/oneulddu/Retrine/commit/3438e371053857b67f1bdd9bcf64f49bc80546f7))
* Consolidate evidence collection for redesigned album track cells into a single traversal ([e218317](https://github.com/oneulddu/Retrine/commit/e218317a7c37b3c137f04ae3cf509e1c6d6586ff))
* Remove redundant traversals and transformations in redesigned playlist headers and rows ([777b9aa](https://github.com/oneulddu/Retrine/commit/777b9aafc38bfaccdeb5210fb898f3bd25f0a4e1))
* Optimize player progress bar, motion, and visualizer frame rates ([a2b4cb0](https://github.com/oneulddu/Retrine/commit/a2b4cb03acf295fdfd0a6932dc0618abbce5234a))
* Added caching for harness planner directory and import snapshots ([e035693](https://github.com/oneulddu/Retrine/commit/e0356931eb4db9c4880bf7b3ae3068ef57f09a5b))

## [1.0.4-beta.2](https://github.com/oneulddu/Retrine/compare/v1.0.4-beta.1...v1.0.4-beta.2) (2026-12-21)


### Fixes

* SwiftUI 기반 다른 기기 재생 배너 숨김 미적용 수정 ([#286](https://github.com/oneulddu/Retrine/issues/286)) ([7fc5329](https://github.com/oneulddu/Retrine/commit/7fc5329f6001f9ff2e741a2b445d03b643db0fc6))
* 검색 화면 커스텀 배경 가림 및 과도한 어두워짐 수정 ([#283](https://github.com/oneulddu/Retrine/issues/283)) ([b7bc7aa](https://github.com/oneulddu/Retrine/commit/b7bc7aaf74447767f03c35c3e0f98a6b78dab90e))
* 기본 탭 Apple 심볼·한국어 제목 축약 폴백 적용 ([#278](https://github.com/oneulddu/Retrine/issues/278)) ([383d331](https://github.com/oneulddu/Retrine/commit/383d3317ba1f42f4117dcc42957218a8b51dbb9a))
* 듣기 통계 상위 10명·보관함에 커스텀 아티스트 사진 표시 ([#281](https://github.com/oneulddu/Retrine/issues/281)) ([20383db](https://github.com/oneulddu/Retrine/commit/20383db94289eacc5701bae9db9230b6d2737bca)), closes [#250](https://github.com/oneulddu/Retrine/issues/250)
* 라이트 테마 풀블리드 플레이리스트 진입 상태바·제목 대비 보정 ([#279](https://github.com/oneulddu/Retrine/issues/279)) ([5febcf0](https://github.com/oneulddu/Retrine/commit/5febcf024a7bc72a93d983f4b70ae2c3a52ee1a5))
* 라이트 테마 플레이리스트 충돌·시각 오류 및 아티스트 히어로 블러 전환 개선 ([#277](https://github.com/oneulddu/Retrine/issues/277)) ([8a0b542](https://github.com/oneulddu/Retrine/commit/8a0b5424fa21e694d1405c80a5077232da305dbc))
* 비기본 배경 적용 시 보관함 항목 검은 사각 배경 제거 ([#281](https://github.com/oneulddu/Retrine/issues/281)) ([135284b](https://github.com/oneulddu/Retrine/commit/135284b6dba055bf41538078813002376d8420a7))
* 설정 검색창 활성화·닫기 시 우측 밀림 수정 ([#282](https://github.com/oneulddu/Retrine/issues/282)) ([ad944ae](https://github.com/oneulddu/Retrine/commit/ad944ae5cf0b12e0fc1264c78031cc249a28b023))
* 설치 후 CoreDevice 델타 캐시와 임시 서명 IPA 정리 ([fc105dd](https://github.com/oneulddu/Retrine/commit/fc105dd7d4a428bb810d98974bb878be5854aed2))
* 아티스트 좋아요 곡 전환 시 검색창 사라짐 수정 ([#290](https://github.com/oneulddu/Retrine/issues/290)) ([3e831b3](https://github.com/oneulddu/Retrine/commit/3e831b3f5f06565f99ea36c8aeb90635c914fa0f))
* 앨범 검색어 삭제 시 포커스 유지 및 메뉴 복귀 상태 보존 ([#282](https://github.com/oneulddu/Retrine/issues/282)) ([ab38c6a](https://github.com/oneulddu/Retrine/commit/ab38c6abf101d7bdcfd20cbff261606b88702328))
* 앨범 트랙 번호 활성화 시 무한 레이아웃 멈춤 수정 ([b364a33](https://github.com/oneulddu/Retrine/commit/b364a33c2dfd846e961148208c8f896679129f56))
* 재설계 가사 다중 화자·그룹 색상과 교차 정렬 지원 ([d77643b](https://github.com/oneulddu/Retrine/commit/d77643b586b88d6555c3c9675b5dbcb9caa6e329))
* 재설계 가사 마이크 뒤까지 표시 선택 옵션 추가 ([#291](https://github.com/oneulddu/Retrine/issues/291)) ([61e3ac1](https://github.com/oneulddu/Retrine/commit/61e3ac1f5582a02ba9ec87b14963229a4f016d28))
* 재설계 가사 색상 커버 연동 옵션 추가 ([#280](https://github.com/oneulddu/Retrine/issues/280)) ([3642817](https://github.com/oneulddu/Retrine/commit/36428175101ec378443a6b71d7e19ba0e01e5c4b))
* 재설계 미니 플레이어 첫 확장 시 아트워크 사라짐·배경 어긋남 수정 ([#286](https://github.com/oneulddu/Retrine/issues/286)) ([fd82d81](https://github.com/oneulddu/Retrine/commit/fd82d81503fb9889295150917a3a83c57d89f8e5))
* 재설계 미니·전체 플레이어 진행 막대 양끝 여백 및 끝점 채움 보정 ([#286](https://github.com/oneulddu/Retrine/issues/286)) ([e06a833](https://github.com/oneulddu/Retrine/commit/e06a8335bbc9a3962a6191a76435eb895313802b))
* 재설계 상세 화면 대형 내비게이션 제목 중복 차단 ([f6e9a61](https://github.com/oneulddu/Retrine/commit/f6e9a61196b798b14130d6bc8b94ea2a0142e59a))
* 재설계 플레이어 아티스트 시트 열림 흔들림·깜빡임 수정 ([#285](https://github.com/oneulddu/Retrine/issues/285)) ([9af4a53](https://github.com/oneulddu/Retrine/commit/9af4a532a5e64a600ea5b121a99fa261f9d430a0))
* 재설계 플레이어 요소 글래스 없음 배경 제거 ([#256](https://github.com/oneulddu/Retrine/issues/256)) ([84736fd](https://github.com/oneulddu/Retrine/commit/84736fd2432ed978d6279cf95608c25d255b024c))
* 좋아요 변경 시 아티스트 구독 스냅샷·정렬을 백그라운드로 분리 ([#286](https://github.com/oneulddu/Retrine/issues/286)) ([9e74fb5](https://github.com/oneulddu/Retrine/commit/9e74fb5c394234d07e3fd755f995640a19124ff2))
* 좋아요 표시한 곡 상단 스크롤 시 하트 아이콘 튐 수정 ([#281](https://github.com/oneulddu/Retrine/issues/281)) ([91dd096](https://github.com/oneulddu/Retrine/commit/91dd0968baa3d809e66dc81d3102058d318298bf))
* 축소 탭 바 검색 알약 누락 및 기본 검색 탭 판별 수정 ([#277](https://github.com/oneulddu/Retrine/issues/277)) ([e4fb0fc](https://github.com/oneulddu/Retrine/commit/e4fb0fc96b84788a758f047d41695d1fe47682f7))
* 플레이리스트 재생 수 스크롤 지연 및 검색 누락 수정 ([#281](https://github.com/oneulddu/Retrine/issues/281)) ([eb1abac](https://github.com/oneulddu/Retrine/commit/eb1abac8ed532f4b34b6287eb54d00f4ed62b51e))
* 홈 단축 카드 아티스트 아바타 검은 사각 배경 제거 ([#277](https://github.com/oneulddu/Retrine/issues/277)) ([95c81c9](https://github.com/oneulddu/Retrine/commit/95c81c9dd9a761f18fb63b9ff7f93fb71c327b9f))
* 홈 추천 숨김 시 스크롤바 크기 급변 및 데이터소스 추적 수정 ([#281](https://github.com/oneulddu/Retrine/issues/281)) ([943b6f0](https://github.com/oneulddu/Retrine/commit/943b6f01224eafb6cf79ba6442be7797ce78e92b))

<!-- en -->
**English**

### Fixes

* Fixed the other device playback banner not hiding in SwiftUI ([#286](https://github.com/oneulddu/Retrine/issues/286)) ([7fc5329](https://github.com/oneulddu/Retrine/commit/7fc5329f6001f9ff2e741a2b445d03b643db0fc6))
* Fixed the custom background being obscured and excessively dimmed on the search screen. ([#283](https://github.com/oneulddu/Retrine/issues/283)) ([b7bc7aa](https://github.com/oneulddu/Retrine/commit/b7bc7aaf74447767f03c35c3e0f98a6b78dab90e))
* Applied fallbacks for default tab Apple symbols and Korean title abbreviations ([#278](https://github.com/oneulddu/Retrine/issues/278)) ([383d331](https://github.com/oneulddu/Retrine/commit/383d3317ba1f42f4117dcc42957218a8b51dbb9a))
* Display custom artist photos in the library and top 10 listening stats ([#281](https://github.com/oneulddu/Retrine/issues/281)) ([20383db](https://github.com/oneulddu/Retrine/commit/20383db94289eacc5701bae9db9230b6d2737bca)), closes [#250](https://github.com/oneulddu/Retrine/issues/250)
* Adjusted status bar and title contrast when opening full-bleed playlists in light theme ([#279](https://github.com/oneulddu/Retrine/issues/279)) ([5febcf0](https://github.com/oneulddu/Retrine/commit/5febcf024a7bc72a93d983f4b70ae2c3a52ee1a5))
* Fixed playlist crashes and visual glitches in light theme, and improved artist hero blur transitions ([#277](https://github.com/oneulddu/Retrine/issues/277)) ([8a0b542](https://github.com/oneulddu/Retrine/commit/8a0b5424fa21e694d1405c80a5077232da305dbc))
* Remove black rectangular background on library items when using non-default backgrounds ([#281](https://github.com/oneulddu/Retrine/issues/281)) ([135284b](https://github.com/oneulddu/Retrine/commit/135284b6dba055bf41538078813002376d8420a7))
* Fixed rightward shift when opening or closing the settings search bar ([#282](https://github.com/oneulddu/Retrine/issues/282)) ([ad944ae](https://github.com/oneulddu/Retrine/commit/ad944ae5cf0b12e0fc1264c78031cc249a28b023))
* Clean up CoreDevice delta cache and temporary signed IPAs after installation ([fc105dd](https://github.com/oneulddu/Retrine/commit/fc105dd7d4a428bb810d98974bb878be5854aed2))
* Fixed an issue where the search bar disappeared when switching to artist liked songs ([#290](https://github.com/oneulddu/Retrine/issues/290)) ([3e831b3](https://github.com/oneulddu/Retrine/commit/3e831b3f5f06565f99ea36c8aeb90635c914fa0f))
* Maintained focus and preserved menu return state when clearing album search terms ([#282](https://github.com/oneulddu/Retrine/issues/282)) ([ab38c6a](https://github.com/oneulddu/Retrine/commit/ab38c6abf101d7bdcfd20cbff261606b88702328))
* Fixed an infinite layout freeze when enabling album track numbers ([b364a33](https://github.com/oneulddu/Retrine/commit/b364a33c2dfd846e961148208c8f896679129f56))
* Support for multi-speaker/group colors and alternating alignment in redesigned lyrics ([d77643b](https://github.com/oneulddu/Retrine/commit/d77643b586b88d6555c3c9675b5dbcb9caa6e329))
* Added an option to display redesigned lyrics behind the mic ([#291](https://github.com/oneulddu/Retrine/issues/291)) ([61e3ac1](https://github.com/oneulddu/Retrine/commit/61e3ac1f5582a02ba9ec87b14963229a4f016d28))
* Added an option to sync redesigned lyrics color with the cover art ([#280](https://github.com/oneulddu/Retrine/issues/280)) ([3642817](https://github.com/oneulddu/Retrine/commit/36428175101ec378443a6b71d7e19ba0e01e5c4b))
* Fixed artwork disappearing and background misalignment when first expanding the redesigned mini player ([#286](https://github.com/oneulddu/Retrine/issues/286)) ([fd82d81](https://github.com/oneulddu/Retrine/commit/fd82d81503fb9889295150917a3a83c57d89f8e5))
* Adjusted progress bar margins and endpoint fill in the redesigned mini and full players ([#286](https://github.com/oneulddu/Retrine/issues/286)) ([e06a833](https://github.com/oneulddu/Retrine/commit/e06a8335bbc9a3962a6191a76435eb895313802b))
* Prevented duplicate large navigation titles on the redesigned detail screen ([f6e9a61](https://github.com/oneulddu/Retrine/commit/f6e9a61196b798b14130d6bc8b94ea2a0142e59a))
* Fixed jitter and flickering when opening the artist sheet in the redesigned player. ([#285](https://github.com/oneulddu/Retrine/issues/285)) ([9af4a53](https://github.com/oneulddu/Retrine/commit/9af4a532a5e64a600ea5b121a99fa261f9d430a0))
* Redesigned player elements: removed glass and background ([#256](https://github.com/oneulddu/Retrine/issues/256)) ([84736fd](https://github.com/oneulddu/Retrine/commit/84736fd2432ed978d6279cf95608c25d255b024c))
* Moved artist subscription snapshots and sorting to the background when likes change ([#286](https://github.com/oneulddu/Retrine/issues/286)) ([9e74fb5](https://github.com/oneulddu/Retrine/commit/9e74fb5c394234d07e3fd755f995640a19124ff2))
* Fix heart icon jitter when scrolling to the top of Liked Songs ([#281](https://github.com/oneulddu/Retrine/issues/281)) ([91dd096](https://github.com/oneulddu/Retrine/commit/91dd0968baa3d809e66dc81d3102058d318298bf))
* Fixed missing search pill in collapsed tab bar and corrected default search tab detection ([#277](https://github.com/oneulddu/Retrine/issues/277)) ([e4fb0fc](https://github.com/oneulddu/Retrine/commit/e4fb0fc96b84788a758f047d41695d1fe47682f7))
* Fix playlist play count scroll lag and search omissions ([#281](https://github.com/oneulddu/Retrine/issues/281)) ([eb1abac](https://github.com/oneulddu/Retrine/commit/eb1abac8ed532f4b34b6287eb54d00f4ed62b51e))
* Removed black square background from artist avatars on home shortcut cards ([#277](https://github.com/oneulddu/Retrine/issues/277)) ([95c81c9](https://github.com/oneulddu/Retrine/commit/95c81c9dd9a761f18fb63b9ff7f93fb71c327b9f))
* Fix sudden scrollbar resizing and data source tracking when hiding home recommendations ([#281](https://github.com/oneulddu/Retrine/issues/281)) ([943b6f0](https://github.com/oneulddu/Retrine/commit/943b6f01224eafb6cf79ba6442be7797ce78e92b))

## [1.0.4-beta.1](https://github.com/oneulddu/Retrine/compare/v1.0.3...v1.0.4-beta.1) (2026-12-20)


### Fixes

* 9.2.10 모드 변경과 오프라인 백업 기본값 지원 ([9d241fb](https://github.com/oneulddu/Retrine/commit/9d241fb022325dadff110808402a23e7e9d63022))
* AutoMix 전환 시 진행 막대 발광 및 상태 표시 추가 ([#235](https://github.com/oneulddu/Retrine/issues/235)) ([977eea8](https://github.com/oneulddu/Retrine/commit/977eea8fa202fa895d4c2a1239870159ba60e42c))
* Spotify 9.2.10 지원 ([0941ea0](https://github.com/oneulddu/Retrine/commit/0941ea0d5e71dd420a2f749a3f3e746394912f6d))
* 기본 배포 대상을 Spotify 9.2.6으로 복원 ([2b90dc1](https://github.com/oneulddu/Retrine/commit/2b90dc1cbf3f4b2ed231219636e29836e1001cf2))
* 노래방 마이크 직접 스와이프 슬라이더·원형 로딩 재설계 ([#245](https://github.com/oneulddu/Retrine/issues/245)) ([5965e95](https://github.com/oneulddu/Retrine/commit/5965e956c4510a5532b6e33c98f7b9f3490d3ab8))
* 다른 기기 재생 안내 배너 위치 보정 및 숨기기 옵션 추가 ([#271](https://github.com/oneulddu/Retrine/issues/271)) ([fa4a445](https://github.com/oneulddu/Retrine/commit/fa4a44506de92bd9023553a97af6a9401e638518))
* 비활성 전환 시 미니 플레이어 텍스트 밀림 수정 ([#271](https://github.com/oneulddu/Retrine/issues/271)) ([3ff7dbe](https://github.com/oneulddu/Retrine/commit/3ff7dbeac255be65c3c9c03387a2f2c32a78dd13))
* 설정 검색창 커서에 사용자 지정 강조색 적용 ([#271](https://github.com/oneulddu/Retrine/issues/271)) ([8b51899](https://github.com/oneulddu/Retrine/commit/8b518990a4ee70e37262553cf206aa7cba35cab8))
* 셰이더 라이브러리 첫 조회 비동기화 및 내장 셰이더 스캔 우회 ([#261](https://github.com/oneulddu/Retrine/issues/261)) ([6d939ee](https://github.com/oneulddu/Retrine/commit/6d939eeca9d60387d7b03fe18ce53cf7162442f2))
* 숨긴 발매로 빈 디스코그래피 섹션 제목이 남는 문제 수정 ([#269](https://github.com/oneulddu/Retrine/issues/269)) ([77a8929](https://github.com/oneulddu/Retrine/commit/77a89299634bc33cd087569412c955fdac664719))
* 아티스트 스크롤 제목 전환 중 중복 글자 깨짐 수정 ([#275](https://github.com/oneulddu/Retrine/issues/275)) ([4668df9](https://github.com/oneulddu/Retrine/commit/4668df9a35404d05864be4839b09ff06089b7305))
* 아티스트 좋아요 곡 검색 결과 없음 문구 겹침 수정 ([#265](https://github.com/oneulddu/Retrine/issues/265)) ([8ced2cc](https://github.com/oneulddu/Retrine/commit/8ced2cc7009a28bc82a7ed19a581bad35219245c))
* 아티스트 좋아요 곡 검색 결과 없음 안내 문구 수정 ([#265](https://github.com/oneulddu/Retrine/issues/265)) ([ee52644](https://github.com/oneulddu/Retrine/commit/ee526445c77899e4ab0d2be12291fc1c5a707359))
* 아티스트 최신 발매 카드 글래스 테두리 누락 수정 ([#264](https://github.com/oneulddu/Retrine/issues/264)) ([c60ca21](https://github.com/oneulddu/Retrine/commit/c60ca2191daa3ba4f148902a4b20b5dc502d0986))
* 아티스트 프로필 팔로우 버튼 하트 아이콘 옵션 추가 ([#270](https://github.com/oneulddu/Retrine/issues/270)) ([f1327ed](https://github.com/oneulddu/Retrine/commit/f1327ed0f6852579f0cd696c32848468815076a7))
* 앨범 검색창 스크롤 고정 설정 반영 및 검색 결과 곡 액션 추가 ([#249](https://github.com/oneulddu/Retrine/issues/249)) ([c035ac8](https://github.com/oneulddu/Retrine/commit/c035ac8d94c87340818cb11a3a39ecc6284beb4c))
* 앨범 콘서트 검은 막대 제거 및 아티스트 검색 커서 강조색 적용 ([#265](https://github.com/oneulddu/Retrine/issues/265)) ([d540c8f](https://github.com/oneulddu/Retrine/commit/d540c8f5caa74a122fd252ff278afc2c3977d022))
* 앱 화면 사용자 지정 배경 옵션 추가 ([#272](https://github.com/oneulddu/Retrine/issues/272)) ([c0715f6](https://github.com/oneulddu/Retrine/commit/c0715f665b784cb72882be640694bc4529efd2a9))
* 오프라인 백업 숨기기 옵션 추가 및 오프라인 액세스 분리 ([#267](https://github.com/oneulddu/Retrine/issues/267)) ([430ee4d](https://github.com/oneulddu/Retrine/commit/430ee4ddd24b9fa5f8663af5b97ead93fc7e7356))
* 재설계 가사 기본 보컬 색상을 흰색·하늘색으로 정리 ([4d3019b](https://github.com/oneulddu/Retrine/commit/4d3019b1a9b6134da0ad3e8296117a04f5c706a2))
* 재설계 가사 색상 사용자 지정 옵션 추가 ([#257](https://github.com/oneulddu/Retrine/issues/257)) ([7e89f5f](https://github.com/oneulddu/Retrine/commit/7e89f5f064b58c17b68dfa3d0ff8dcf4d8e15b0d))
* 재설계 앨범 저장 곡의 긴 재생 수와 제목 겹침 수정 ([#274](https://github.com/oneulddu/Retrine/issues/274)) ([54f07a2](https://github.com/oneulddu/Retrine/commit/54f07a2cb8556de32455f780a8732a2385ad41ea))
* 재설계 플레이어 요소 스타일 및 숨기기 옵션 추가 ([#256](https://github.com/oneulddu/Retrine/issues/256)) ([aaab22f](https://github.com/oneulddu/Retrine/commit/aaab22f8bec5b56ef416c4a9d5c97d1e852a9ebf))
* 재설계 홈 스크롤바 좌측 이탈·크기 튐 수정 ([#263](https://github.com/oneulddu/Retrine/issues/263)) ([5174885](https://github.com/oneulddu/Retrine/commit/5174885e1ba0326b3cb40a7ee51026c1d975c272))
* 좋아요 표시한 곡 하트 배지 축소 및 초기 헤더 배치 수정 ([#262](https://github.com/oneulddu/Retrine/issues/262)) ([f667818](https://github.com/oneulddu/Retrine/commit/f66781857d3fe489922818a7cc97a4f49ebae108))
* 커스텀 뮤직비디오 종료·검색 카드 오류 수정 및 플레이어 메뉴 분리 ([#260](https://github.com/oneulddu/Retrine/issues/260)) ([b6ea3dc](https://github.com/oneulddu/Retrine/commit/b6ea3dcdca0c169412abe1a8e5c7013323d5e759))
* 코러스만 있는 솔로곡이 듀엣 색상으로 표시되는 문제 수정 ([#273](https://github.com/oneulddu/Retrine/issues/273)) ([0b6f6ef](https://github.com/oneulddu/Retrine/commit/0b6f6ef769749ec9462cc24c3de1aa1b482ece78))
* 플레이리스트 추천 숨김 시 하단 스크롤 튐 수정 ([#266](https://github.com/oneulddu/Retrine/issues/266)) ([89ef3b1](https://github.com/oneulddu/Retrine/commit/89ef3b12f7fa4ab3421e60f5a00d000e765c18ef))
* 화면별 곡 재생 수 표시·숨김 및 아티스트 인기 곡 표시 수 설정 추가 ([#268](https://github.com/oneulddu/Retrine/issues/268)) ([9c94356](https://github.com/oneulddu/Retrine/commit/9c9435644826fa84d603ab7bfbabbe7afd0594ee))


### Performance

* 셰이더 오프스크린 컴파일 계측 및 모션 프리페치 제어 ([e7ef9eb](https://github.com/oneulddu/Retrine/commit/e7ef9ebf585fee9f161f04e724b85a977217f099))
* 잠금 화면 셰이더 가사 카드 네이티브 렌더링 전환 ([9a5e531](https://github.com/oneulddu/Retrine/commit/9a5e531094cc66004d0a1335cb8919ab13f07f4d))
* 홈 초기 분류 시 선반 기록 저장 일괄 처리 ([#271](https://github.com/oneulddu/Retrine/issues/271)) ([23864c5](https://github.com/oneulddu/Retrine/commit/23864c56ef51002b44fd2057f46cf6d02c4b10cf))

<!-- en -->
**English**

### Fixes

* Support 9.2.10 mode changes and default offline backup ([9d241fb](https://github.com/oneulddu/Retrine/commit/9d241fb022325dadff110808402a23e7e9d63022))
* Added progress bar glow and status display during AutoMix transitions. ([#235](https://github.com/oneulddu/Retrine/issues/235)) ([977eea8](https://github.com/oneulddu/Retrine/commit/977eea8fa202fa895d4c2a1239870159ba60e42c))
* Support Spotify 9.2.10 ([0941ea0](https://github.com/oneulddu/Retrine/commit/0941ea0d5e71dd420a2f749a3f3e746394912f6d))
* Restore default deployment target to Spotify 9.2.6 ([2b90dc1](https://github.com/oneulddu/Retrine/commit/2b90dc1cbf3f4b2ed231219636e29836e1001cf2))
* Redesigned karaoke mic direct-swipe slider and circular loading ([#245](https://github.com/oneulddu/Retrine/issues/245)) ([5965e95](https://github.com/oneulddu/Retrine/commit/5965e956c4510a5532b6e33c98f7b9f3490d3ab8))
* Adjust playback banner position for other devices and add hide option ([#271](https://github.com/oneulddu/Retrine/issues/271)) ([fa4a445](https://github.com/oneulddu/Retrine/commit/fa4a44506de92bd9023553a97af6a9401e638518))
* Fix mini player text shifting when switching to inactive ([#271](https://github.com/oneulddu/Retrine/issues/271)) ([3ff7dbe](https://github.com/oneulddu/Retrine/commit/3ff7dbeac255be65c3c9c03387a2f2c32a78dd13))
* Apply custom accent color to settings search bar cursor ([#271](https://github.com/oneulddu/Retrine/issues/271)) ([8b51899](https://github.com/oneulddu/Retrine/commit/8b518990a4ee70e37262553cf206aa7cba35cab8))
* Made initial shader library lookup asynchronous and bypassed built-in shader scanning ([#261](https://github.com/oneulddu/Retrine/issues/261)) ([6d939ee](https://github.com/oneulddu/Retrine/commit/6d939eeca9d60387d7b03fe18ce53cf7162442f2))
* Fix empty discography section titles remaining from hidden releases ([#269](https://github.com/oneulddu/Retrine/issues/269)) ([77a8929](https://github.com/oneulddu/Retrine/commit/77a89299634bc33cd087569412c955fdac664719))
* Fix corrupted duplicate characters during artist scroll title transition ([#275](https://github.com/oneulddu/Retrine/issues/275)) ([4668df9](https://github.com/oneulddu/Retrine/commit/4668df9a35404d05864be4839b09ff06089b7305))
* Fix overlapping 'no search results' text in artist liked songs ([#265](https://github.com/oneulddu/Retrine/issues/265)) ([8ced2cc](https://github.com/oneulddu/Retrine/commit/8ced2cc7009a28bc82a7ed19a581bad35219245c))
* Update 'no search results' message in artist liked songs ([#265](https://github.com/oneulddu/Retrine/issues/265)) ([ee52644](https://github.com/oneulddu/Retrine/commit/ee526445c77899e4ab0d2be12291fc1c5a707359))
* Fixed the missing glass border on the artist's latest release card ([#264](https://github.com/oneulddu/Retrine/issues/264)) ([c60ca21](https://github.com/oneulddu/Retrine/commit/c60ca2191daa3ba4f148902a4b20b5dc502d0986))
* Add heart icon option to artist profile follow button ([#270](https://github.com/oneulddu/Retrine/issues/270)) ([f1327ed](https://github.com/oneulddu/Retrine/commit/f1327ed0f6852579f0cd696c32848468815076a7))
* Apply sticky scroll setting to album search bar and add track actions to search results ([#249](https://github.com/oneulddu/Retrine/issues/249)) ([c035ac8](https://github.com/oneulddu/Retrine/commit/c035ac8d94c87340818cb11a3a39ecc6284beb4c))
* Remove black bar in album concerts and apply accent color to artist search cursor ([#265](https://github.com/oneulddu/Retrine/issues/265)) ([d540c8f](https://github.com/oneulddu/Retrine/commit/d540c8f5caa74a122fd252ff278afc2c3977d022))
* Add custom background options for app screens ([#272](https://github.com/oneulddu/Retrine/issues/272)) ([c0715f6](https://github.com/oneulddu/Retrine/commit/c0715f665b784cb72882be640694bc4529efd2a9))
* Added an option to hide offline backups and separated offline access ([#267](https://github.com/oneulddu/Retrine/issues/267)) ([430ee4d](https://github.com/oneulddu/Retrine/commit/430ee4ddd24b9fa5f8663af5b97ead93fc7e7356))
* Standardize default vocal colors in redesigned lyrics to white and light blue ([4d3019b](https://github.com/oneulddu/Retrine/commit/4d3019b1a9b6134da0ad3e8296117a04f5c706a2))
* Add custom color options for redesigned lyrics ([#257](https://github.com/oneulddu/Retrine/issues/257)) ([7e89f5f](https://github.com/oneulddu/Retrine/commit/7e89f5f064b58c17b68dfa3d0ff8dcf4d8e15b0d))
* Fix overlap between long play counts and titles for saved tracks in redesigned album ([#274](https://github.com/oneulddu/Retrine/issues/274)) ([54f07a2](https://github.com/oneulddu/Retrine/commit/54f07a2cb8556de32455f780a8732a2385ad41ea))
* Add element styling and hide options for redesigned player ([#256](https://github.com/oneulddu/Retrine/issues/256)) ([aaab22f](https://github.com/oneulddu/Retrine/commit/aaab22f8bec5b56ef416c4a9d5c97d1e852a9ebf))
* Fixed the scrollbar shifting to the left and jumping in size on the redesigned Home. ([#263](https://github.com/oneulddu/Retrine/issues/263)) ([5174885](https://github.com/oneulddu/Retrine/commit/5174885e1ba0326b3cb40a7ee51026c1d975c272))
* Reduced heart badge size for liked songs and adjusted initial header layout ([#262](https://github.com/oneulddu/Retrine/issues/262)) ([f667818](https://github.com/oneulddu/Retrine/commit/f66781857d3fe489922818a7cc97a4f49ebae108))
* Fixed errors with closing custom music videos and search cards, and separated the player menu ([#260](https://github.com/oneulddu/Retrine/issues/260)) ([b6ea3dc](https://github.com/oneulddu/Retrine/commit/b6ea3dcdca0c169412abe1a8e5c7013323d5e759))
* Fix solo tracks with chorus displaying duet colors ([#273](https://github.com/oneulddu/Retrine/issues/273)) ([0b6f6ef](https://github.com/oneulddu/Retrine/commit/0b6f6ef769749ec9462cc24c3de1aa1b482ece78))
* Fixed bottom scroll jumping when hiding playlist recommendations. ([#266](https://github.com/oneulddu/Retrine/issues/266)) ([89ef3b1](https://github.com/oneulddu/Retrine/commit/89ef3b12f7fa4ab3421e60f5a00d000e765c18ef))
* Add settings to toggle track play counts per screen and configure visible artist top tracks ([#268](https://github.com/oneulddu/Retrine/issues/268)) ([9c94356](https://github.com/oneulddu/Retrine/commit/9c9435644826fa84d603ab7bfbabbe7afd0594ee))

### Performance

* Shader off-screen compilation instrumentation and motion prefetch control ([e7ef9eb](https://github.com/oneulddu/Retrine/commit/e7ef9ebf585fee9f161f04e724b85a977217f099))
* Switched lock screen shader lyrics card to native rendering ([9a5e531](https://github.com/oneulddu/Retrine/commit/9a5e531094cc66004d0a1335cb8919ab13f07f4d))
* Batch save shelf history during initial home sorting ([#271](https://github.com/oneulddu/Retrine/issues/271)) ([23864c5](https://github.com/oneulddu/Retrine/commit/23864c56ef51002b44fd2057f46cf6d02c4b10cf))

## [1.0.3](https://github.com/oneulddu/Retrine/compare/v1.0.3-beta.3...v1.0.3) (2026-12-19)


### Fixes

* 디스코그래피 전체 보기 배치 업데이트 후 스크롤 크기 재적합 예약 ([6fec74d](https://github.com/oneulddu/Retrine/commit/6fec74d6083660736c094873a29c7cbedf2bee4d)), closes [#248](https://github.com/oneulddu/Retrine/issues/248)
* 무료 계정 네이티브 재생 화면 더보기 메뉴 인식 보강 ([#253](https://github.com/oneulddu/Retrine/issues/253)) ([8dba398](https://github.com/oneulddu/Retrine/commit/8dba398217e3e65e8503e31d26bc1a45737dcd16))
* 미니플레이어 진행 막대 및 좋아요한 곡 시각 버그 수정 ([#252](https://github.com/oneulddu/Retrine/issues/252)) ([7f6f958](https://github.com/oneulddu/Retrine/commit/7f6f958d52114b594672f1fc49802e8f086e7a1e))
* 미니플레이어 펼치기 전환 마스크 이중 축소 여백 제거 ([efb0e94](https://github.com/oneulddu/Retrine/commit/efb0e940b673f85fe96c41b54005a57b486f0f74))
* 보관함 고정 그리드 항목의 불필요한 회색 박스 제거 ([c74ae34](https://github.com/oneulddu/Retrine/commit/c74ae346c3f899cb9ec7f915437376c89c9b82b9)), closes [#246](https://github.com/oneulddu/Retrine/issues/246)
* 아티스트 검색·정렬 저장, 당겨서 검색 토글 및 앨범 검색 UI 개선 ([#249](https://github.com/oneulddu/Retrine/issues/249)) ([082e53c](https://github.com/oneulddu/Retrine/commit/082e53ce23b6852bfc64e9be81bf185e0107c2da))
* 아티스트 아바타 URL 접미사 정규화 및 중첩 클리핑 보정 ([#250](https://github.com/oneulddu/Retrine/issues/250)) ([5087ec2](https://github.com/oneulddu/Retrine/commit/5087ec2ecbb0cee1fad09ba4e6f7eb4b9b48ea03))
* 아티스트 아바타 커스텀 프로필 사진 표시 확장 ([#250](https://github.com/oneulddu/Retrine/issues/250)) ([e7c4425](https://github.com/oneulddu/Retrine/commit/e7c4425ae8265df09bdbc3039e367c9f5206dadc))
* 아티스트 좋아요한 곡 검색바 고정 옵션 추가 ([#249](https://github.com/oneulddu/Retrine/issues/249)) ([6cccb04](https://github.com/oneulddu/Retrine/commit/6cccb04d7fb53f3f515ee502276e8a49a41ed845))
* 앨범 검색창 틴트 중립화 및 상단 배치 보정 ([#249](https://github.com/oneulddu/Retrine/issues/249)) ([e694469](https://github.com/oneulddu/Retrine/commit/e6944699a2bec200b3ac9efcca4e9ffde187554f))
* 연결된 뮤직비디오 숨기기·전체 화면 재생 옵션 추가 ([#253](https://github.com/oneulddu/Retrine/issues/253)) ([15bcb12](https://github.com/oneulddu/Retrine/commit/15bcb12704370cb8adc8508be0603f3cf3d8d63c))
* 잠금 화면 스틸 아트워크를 정사각으로 보정하고 설정 문구 보완 ([3acabaa](https://github.com/oneulddu/Retrine/commit/3acabaadeef4c938151a156d855d816e995d0b2f))
* 재설계 아티스트 팔로우 버튼의 팔로우 상태 강조색 복원 ([#247](https://github.com/oneulddu/Retrine/issues/247)) ([85de40f](https://github.com/oneulddu/Retrine/commit/85de40f83f57ea0a5ca5e66e90412a2032841398))
* 좋아요한 곡 추가 행 초기 로드 글래스 적용 보강 ([#252](https://github.com/oneulddu/Retrine/issues/252)) ([24997e5](https://github.com/oneulddu/Retrine/commit/24997e5c1609ef041cc8b4a91aeb0e471ab58391))
* 홈 바로가기 카드에 리퀴드 글래스 적용 ([#255](https://github.com/oneulddu/Retrine/issues/255)) ([433b776](https://github.com/oneulddu/Retrine/commit/433b776388124b0094a3594ccc170acdb90d6ff3))
* 홈 바로가기·아티스트 시트 커스텀 아바타 반영 ([#250](https://github.com/oneulddu/Retrine/issues/250)) ([6c8449b](https://github.com/oneulddu/Retrine/commit/6c8449b61ad6542bdda63cf0b7da00f1b9487800))
* 홈 스크롤 시 접힌 제목 상단 엣지 블러 적용 ([6bdf75b](https://github.com/oneulddu/Retrine/commit/6bdf75b2981ddc31592bcda80643e6ac2d9104bd))

<!-- en -->
**English**

### Fixes

* Scheduled scroll size readjustment after discography view-all batch updates ([6fec74d](https://github.com/oneulddu/Retrine/commit/6fec74d6083660736c094873a29c7cbedf2bee4d)), closes [#248](https://github.com/oneulddu/Retrine/issues/248)
* Improved 'More' menu detection on the native playback screen for free accounts ([#253](https://github.com/oneulddu/Retrine/issues/253)) ([8dba398](https://github.com/oneulddu/Retrine/commit/8dba398217e3e65e8503e31d26bc1a45737dcd16))
* Fixed visual bugs in the mini player progress bar and liked songs ([#252](https://github.com/oneulddu/Retrine/issues/252)) ([7f6f958](https://github.com/oneulddu/Retrine/commit/7f6f958d52114b594672f1fc49802e8f086e7a1e))
* Removed double shrink margin from the mini-player expand transition mask ([efb0e94](https://github.com/oneulddu/Retrine/commit/efb0e940b673f85fe96c41b54005a57b486f0f74))
* Removed unnecessary gray boxes from pinned Library grid items ([c74ae34](https://github.com/oneulddu/Retrine/commit/c74ae346c3f899cb9ec7f915437376c89c9b82b9)), closes [#246](https://github.com/oneulddu/Retrine/issues/246)
* Saved artist search and sorting, pull-to-search toggle, and improved album search UI ([#249](https://github.com/oneulddu/Retrine/issues/249)) ([082e53c](https://github.com/oneulddu/Retrine/commit/082e53ce23b6852bfc64e9be81bf185e0107c2da))
* Normalized artist avatar URL suffixes and corrected nested clipping ([#250](https://github.com/oneulddu/Retrine/issues/250)) ([5087ec2](https://github.com/oneulddu/Retrine/commit/5087ec2ecbb0cee1fad09ba4e6f7eb4b9b48ea03))
* Expanded display of artist avatar custom profile pictures ([#250](https://github.com/oneulddu/Retrine/issues/250)) ([e7c4425](https://github.com/oneulddu/Retrine/commit/e7c4425ae8265df09bdbc3039e367c9f5206dadc))
* Added an option to pin the search bar for artist liked songs ([#249](https://github.com/oneulddu/Retrine/issues/249)) ([6cccb04](https://github.com/oneulddu/Retrine/commit/6cccb04d7fb53f3f515ee502276e8a49a41ed845))
* Neutralized album search bar tint and adjusted top alignment ([#249](https://github.com/oneulddu/Retrine/issues/249)) ([e694469](https://github.com/oneulddu/Retrine/commit/e6944699a2bec200b3ac9efcca4e9ffde187554f))
* Added options to hide linked music videos and play in full screen ([#253](https://github.com/oneulddu/Retrine/issues/253)) ([15bcb12](https://github.com/oneulddu/Retrine/commit/15bcb12704370cb8adc8508be0603f3cf3d8d63c))
* Adjusted lock screen still artwork to square and refined settings text. ([3acabaa](https://github.com/oneulddu/Retrine/commit/3acabaadeef4c938151a156d855d816e995d0b2f))
* Restored the accent color for the following state on the redesigned artist follow button. ([#247](https://github.com/oneulddu/Retrine/issues/247)) ([85de40f](https://github.com/oneulddu/Retrine/commit/85de40f83f57ea0a5ca5e66e90412a2032841398))
* Improved glass effect application on initial load for the Liked Songs add row ([#252](https://github.com/oneulddu/Retrine/issues/252)) ([24997e5](https://github.com/oneulddu/Retrine/commit/24997e5c1609ef041cc8b4a91aeb0e471ab58391))
* Applied Liquid Glass to home shortcut cards ([#255](https://github.com/oneulddu/Retrine/issues/255)) ([433b776](https://github.com/oneulddu/Retrine/commit/433b776388124b0094a3594ccc170acdb90d6ff3))
* Applied custom avatars to home shortcuts and artist sheets ([#250](https://github.com/oneulddu/Retrine/issues/250)) ([6c8449b](https://github.com/oneulddu/Retrine/commit/6c8449b61ad6542bdda63cf0b7da00f1b9487800))
* Applied top edge blur to the collapsed title when scrolling Home ([6bdf75b](https://github.com/oneulddu/Retrine/commit/6bdf75b2981ddc31592bcda80643e6ac2d9104bd))

## [1.0.3-beta.3](https://github.com/oneulddu/Retrine/compare/v1.0.3-beta.2...v1.0.3-beta.3) (2026-12-18)


### Fixes

* Clover 0.0.2 네이티브 잠금화면 카드·성능 프로필·절전 적용 ([8d60797](https://github.com/oneulddu/Retrine/commit/8d607974407b65b945609c1f977c0fdf8c6f8717))
* iOS 27 모달 대기열 시트에 불투명 배경 뷰 적용 ([b119f86](https://github.com/oneulddu/Retrine/commit/b119f863948707a9c1b52f1c010c47b0c7a22690))
* ShaderPort Metal 가사 페이드·마스크 여백 동기화 ([#242](https://github.com/oneulddu/Retrine/issues/242)) ([52ef7b5](https://github.com/oneulddu/Retrine/commit/52ef7b59bbf00ac43d11ca662d9433f20e4d91e6))
* ShaderPort 포맷 재사용·dealloc 해제·일시 렌더 타겟 회수 ([0e2a1f2](https://github.com/oneulddu/Retrine/commit/0e2a1f26fbe00f77844702c1859e8eaf48a42c1a))
* 가사 스크롤 여백·단독 번역 가독성·대기열 모달 배경 개선 ([0fdcff2](https://github.com/oneulddu/Retrine/commit/0fdcff280438cdac1b4318a8428689f0dd7da514))
* 대형 제목 초기 접근성 속성 명시 및 홈 하네스 보강 ([a5b0e87](https://github.com/oneulddu/Retrine/commit/a5b0e875e84eaa7dbdad6f5f99c5927a69c0fcc2))
* 앨범 상단 스크롤 바 색상 경계 제거 및 단행 트랙 행 밀도 개선 ([9b44020](https://github.com/oneulddu/Retrine/commit/9b44020094b23a9b3fa6435aeac176fcdb38a218))
* 앨범 커버·아티스트 프로필 미디어 피커 소유권 및 스테이징 수정 ([f3135c7](https://github.com/oneulddu/Retrine/commit/f3135c734ef77bc7873957228705c46d540e2572))
* 재설계 미니 플레이어 복귀 시 네이티브 제목 깜빡임 수정 ([#244](https://github.com/oneulddu/Retrine/issues/244)) ([53808e4](https://github.com/oneulddu/Retrine/commit/53808e4e7ef38ef1ef920d50112b8b325486f95b))
* 팟캐스트 에피소드 시트 타이머 생명주기 및 백그라운드 일시중지 수정 ([93f7de4](https://github.com/oneulddu/Retrine/commit/93f7de452635fda697f50fa4e69466117e5b4d30))
* 폴더 커버 레이아웃 파일 검증 제거 및 디코드 이미지 캐시 제한 ([f6aa7e7](https://github.com/oneulddu/Retrine/commit/f6aa7e78051e494dd7d1e0436db91bbcd7743a5f))
* 플레이어·미니플레이어 지오메트리 및 닫기 임계값 보정 ([3022786](https://github.com/oneulddu/Retrine/commit/302278643e87ba56464c7ca40a892366feb84026))
* 홈 스크롤 인라인 타이틀 표시 및 대형 제목 하단 여백 보정 ([f311c08](https://github.com/oneulddu/Retrine/commit/f311c08e2f1f98078f1865c7dd63aa94fb6dd777))


### Performance

* 검색 자동완성 레이아웃 스캔 병합 및 중복 재색칠 방지 ([886ecd0](https://github.com/oneulddu/Retrine/commit/886ecd00e81f859d90745070f01db4e31d32e2f7))

<!-- en -->
**English**

### Fixes

* Clover 0.0.2: Applied native lock screen cards, performance profiles, and power saving ([8d60797](https://github.com/oneulddu/Retrine/commit/8d607974407b65b945609c1f977c0fdf8c6f8717))
* Applied an opaque background view to the iOS 27 modal queue sheet ([b119f86](https://github.com/oneulddu/Retrine/commit/b119f863948707a9c1b52f1c010c47b0c7a22690))
* Synchronized lyric fade and mask margins in ShaderPort Metal ([#242](https://github.com/oneulddu/Retrine/issues/242)) ([52ef7b5](https://github.com/oneulddu/Retrine/commit/52ef7b59bbf00ac43d11ca662d9433f20e4d91e6))
* ShaderPort format reuse, release on dealloc, and temporary render target reclamation ([0e2a1f2](https://github.com/oneulddu/Retrine/commit/0e2a1f26fbe00f77844702c1859e8eaf48a42c1a))
* Improved lyrics scroll margins, standalone translation readability, and queue modal background ([0fdcff2](https://github.com/oneulddu/Retrine/commit/0fdcff280438cdac1b4318a8428689f0dd7da514))
* Specify initial accessibility attributes for large titles and reinforce the home harness ([a5b0e87](https://github.com/oneulddu/Retrine/commit/a5b0e875e84eaa7dbdad6f5f99c5927a69c0fcc2))
* Removed album top scroll bar color border and improved single-line track row density ([9b44020](https://github.com/oneulddu/Retrine/commit/9b44020094b23a9b3fa6435aeac176fcdb38a218))
* Fixed media picker ownership and staging for album covers and artist profiles ([f3135c7](https://github.com/oneulddu/Retrine/commit/f3135c734ef77bc7873957228705c46d540e2572))
* Fixed native title flickering when returning to the redesigned mini-player. ([#244](https://github.com/oneulddu/Retrine/issues/244)) ([53808e4](https://github.com/oneulddu/Retrine/commit/53808e4e7ef38ef1ef920d50112b8b325486f95b))
* Fixed podcast episode sheet timer lifecycle and background pause. ([93f7de4](https://github.com/oneulddu/Retrine/commit/93f7de452635fda697f50fa4e69466117e5b4d30))
* Remove folder cover layout file validation and limit decoded image cache ([f6aa7e7](https://github.com/oneulddu/Retrine/commit/f6aa7e78051e494dd7d1e0436db91bbcd7743a5f))
* Adjusted player and mini-player geometry and dismiss thresholds ([3022786](https://github.com/oneulddu/Retrine/commit/302278643e87ba56464c7ca40a892366feb84026))
* Displayed inline title on Home scroll and adjusted bottom margin for large titles ([f311c08](https://github.com/oneulddu/Retrine/commit/f311c08e2f1f98078f1865c7dd63aa94fb6dd777))

### Performance

* Merge search autocomplete layout scans and prevent duplicate repainting ([886ecd0](https://github.com/oneulddu/Retrine/commit/886ecd00e81f859d90745070f01db4e31d32e2f7))

## [1.0.3-beta.2](https://github.com/oneulddu/Retrine/compare/v1.0.3-beta.1...v1.0.3-beta.2) (2026-12-18)


### Features

* 검색 인라인 자동완성 및 결과 행 빠른 추가 ([e146f6d](https://github.com/oneulddu/Retrine/commit/e146f6dfe5e6cec2ecb211d88f06c6db9ec96355))
* 듀엣 가사 색상 구분·영어 라임 하이라이트·AI 적합성 및 검색 미리보기 추가 ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([20ec03c](https://github.com/oneulddu/Retrine/commit/20ec03c33845620e0c403149b44117bc3ccb591a))


### Fixes

* Head Gestures Try 테스트 백그라운드 진입 시 취소 및 잔여 완료 차단 ([2c1f568](https://github.com/oneulddu/Retrine/commit/2c1f5681b53aaa1c1d4dd8cab391bb19843d33ac))
* iPad 플레이리스트 헤더 스크롤·회전 시 트랙 겹침 수정 ([#238](https://github.com/oneulddu/Retrine/issues/238)) ([2563e69](https://github.com/oneulddu/Retrine/commit/2563e69b04df354b51d8946cd0db297fa3fa52ab))
* Redesigned Home 섹션 헤딩 퀵 단축 메뉴 추가 ([2d7dad7](https://github.com/oneulddu/Retrine/commit/2d7dad7138af6418a9e656cd02612fb28a18c0d0))
* 가로 모드 플레이어 세부 레이아웃 및 제어 옵션 확장 ([b2f66a4](https://github.com/oneulddu/Retrine/commit/b2f66a48120cab0867a62f44c049eed325ae55df))
* 가사 단어별 뜻·발음 학습 표시 모드 추가 ([a083fed](https://github.com/oneulddu/Retrine/commit/a083fed49345f281ccdb90bda41455b7e70837a5))
* 검색 상단 결과 색상 입력 깜빡임 수정 및 페이드 개선 ([#233](https://github.com/oneulddu/Retrine/issues/233)) ([69c9239](https://github.com/oneulddu/Retrine/commit/69c9239dbeb992b19966440ff368d01353912614))
* 계정별 로컬 아티스트 프로필 사진·동영상 지정 기능 추가 ([#237](https://github.com/oneulddu/Retrine/issues/237)) ([449aab2](https://github.com/oneulddu/Retrine/commit/449aab2212f3bae4ebeb398239e537c78ddc10d6))
* 대기열 추가 알림 커스터마이징 추가 ([#230](https://github.com/oneulddu/Retrine/issues/230)) ([c096484](https://github.com/oneulddu/Retrine/commit/c096484b733bf343f9689ff0f4483be02fb49856))
* 라이트 테마 및 아트워크 틴트 커스텀 테마 시스템 추가 ([75a4527](https://github.com/oneulddu/Retrine/commit/75a45273467ff80f8bfda602aa7d5c64f7cf20a4))
* 미발매 앨범 카운트다운 표시 추가 ([cab356e](https://github.com/oneulddu/Retrine/commit/cab356e30eb6e149f8ef87a6247a484d09b3b605))
* 백그라운드 진입 시 미사용 ShaderPort 준비 캐시 정리 ([4a32558](https://github.com/oneulddu/Retrine/commit/4a325588ca604d560b1397db1abdbbe53a0670f8))
* 보관함 폴더 로컬 커스텀 커버 사진 지정 기능 추가 ([797d442](https://github.com/oneulddu/Retrine/commit/797d4423cff058a368c13820f34968eee39fa172))
* 셰이더 HDR(EDR) 밝기 확장과 탭 바 주변 셰이더 옵션 추가 ([295944f](https://github.com/oneulddu/Retrine/commit/295944f6dfaed4f6541b9e89afc998bbba3af229))
* 숨긴 UIControl의 합성 비활성 trait를 SGRSourceEnabled에서 구분 ([de34883](https://github.com/oneulddu/Retrine/commit/de34883933c6a1f1b523a157594dba55560f2739))
* 스크린샷·화면 녹화 후 버그 신고 제안 옵션 추가 ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([88624b5](https://github.com/oneulddu/Retrine/commit/88624b5879ba224683fa02a9a8fbec8ecdad8488))
* 스트리밍·로컬 음원 사용자 지정 뮤직비디오 연결·재생 지원 ([#229](https://github.com/oneulddu/Retrine/issues/229)) ([dd3b6fe](https://github.com/oneulddu/Retrine/commit/dd3b6fe28d1ec6788d044a3efd393b90f2e0897b))
* 슬립 타이머 빈 URI 방어 및 대기열 수면 메뉴 개선 ([3e3a7f0](https://github.com/oneulddu/Retrine/commit/3e3a7f0a60976143a46dc5c1d81990bf887a8a6f))
* 아티스트 디스코그래피 대형 커버 선반 분리 및 아트워크 소스 우선순위 분리 ([28bd551](https://github.com/oneulddu/Retrine/commit/28bd551f873eda12e73e91cfb8d1ad2343e7284e))
* 아티스트 좋아요 곡 정렬·검색과 다중 선택 기능 강화 ([7a84692](https://github.com/oneulddu/Retrine/commit/7a846927d56a81d3eb7efa343486fb919bd1a800))
* 아티스트별 좋아요한 곡에서 상단 재생 버튼 숨김 ([#240](https://github.com/oneulddu/Retrine/issues/240)) ([c802cd5](https://github.com/oneulddu/Retrine/commit/c802cd5e98094ebaf5a9fa779c9637dce9eb5be8))
* 앨범·EP 수록곡 곡명·참여 아티스트 검색 옵션 추가 ([#232](https://github.com/oneulddu/Retrine/issues/232)) ([f6d4665](https://github.com/oneulddu/Retrine/commit/f6d4665525f206606a226f1cb54dc1f9edea6f97))
* 앱 아이콘 선택 화면 검색 지원 추가 ([4da9c51](https://github.com/oneulddu/Retrine/commit/4da9c513897d7c067601a7be359fa543142a6cdd))
* 익명 재생 상태 전환 진단 링 버퍼 추가 ([7c84533](https://github.com/oneulddu/Retrine/commit/7c84533a1ccf9686c7742d0e5c37ff3c0332a311))
* 재설계 UI 공통 모션·햅틱 피드백 정책 추가 ([542d672](https://github.com/oneulddu/Retrine/commit/542d672743574af1fbb488c14fae89cc75fef036))
* 재설계 미니 플레이어 스와이프 아트워크 깜빡임 수정 ([#234](https://github.com/oneulddu/Retrine/issues/234)) ([29b0c6e](https://github.com/oneulddu/Retrine/commit/29b0c6ee7125db1530c3f3c61bb299fd734a2648))
* 재설계 팟캐스트 페이지·에피소드 시트 및 제어 추가 ([49f11c1](https://github.com/oneulddu/Retrine/commit/49f11c144d873c6be88886cd4855035937b05a2d))
* 재설계 플레이리스트 애니메이션 히어로 아트워크 지원 추가 ([6e276ef](https://github.com/oneulddu/Retrine/commit/6e276ef727c7955c8b2a1191198fe2254b2d2e6d))
* 좋아요한 곡 당겨서 즉시 검색 기능 추가 ([73994c3](https://github.com/oneulddu/Retrine/commit/73994c32d5b7a3923c91a57414eb1696a5b016b1))
* 커스텀 앨범 커버·로고 통합 관리 화면 및 로컬 디자인 효과 편집기 추가 ([c12b492](https://github.com/oneulddu/Retrine/commit/c12b492adbaafd3f16285126140cdf6c572a9142))
* 컴팩트 제목 삽입 시 페이지 배경 z-order 밀림 수정 ([71159c5](https://github.com/oneulddu/Retrine/commit/71159c522aaa032b1dee5938c732cf53189f6350))
* 플레이리스트 Card 레이아웃 정적 커버와 제목 겹침 수정 ([#239](https://github.com/oneulddu/Retrine/issues/239)) ([f4e8767](https://github.com/oneulddu/Retrine/commit/f4e87675fbafa577b9d506ad1247f2d9650125c4))
* 플레이리스트 당겨서 검색 및 앨범·플레이리스트 상세 정돈 ([c590915](https://github.com/oneulddu/Retrine/commit/c590915744d6bd3d73ac894f3832bb0b42360d8b))
* 플레이어 패널 전환 취소·컨텍스트 제어·트랙 모션 개선 ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([d2a5c67](https://github.com/oneulddu/Retrine/commit/d2a5c6724a051f0c7b588cb79b7ded6d0263ae2b))
* 홈·보관함 흐르는 배경과 좋아요한 곡 블루 글래스 스타일 추가 ([20311a1](https://github.com/oneulddu/Retrine/commit/20311a1970d7cdd6cdc8216f8386a0534962cd67))


### Performance

* PlayerState 위치 리포트 핫패스 할당 및 옵저버 탐색 제거 ([e595fd4](https://github.com/oneulddu/Retrine/commit/e595fd48ed3047926ba7390e183156a64d4650cf))

<!-- en -->
**English**

### Features

* Inline search autocomplete and quick add for result rows ([e146f6d](https://github.com/oneulddu/Retrine/commit/e146f6dfe5e6cec2ecb211d88f06c6db9ec96355))
* Added duet lyric color coding, English rhyme highlighting, and AI suitability and search preview ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([20ec03c](https://github.com/oneulddu/Retrine/commit/20ec03c33845620e0c403149b44117bc3ccb591a))

### Fixes

* Cancels the Head Gestures Try test and prevents pending completions when entering the background ([2c1f568](https://github.com/oneulddu/Retrine/commit/2c1f5681b53aaa1c1d4dd8cab391bb19843d33ac))
* Fixed tracks overlapping with the playlist header when scrolling or rotating on iPad. ([#238](https://github.com/oneulddu/Retrine/issues/238)) ([2563e69](https://github.com/oneulddu/Retrine/commit/2563e69b04df354b51d8946cd0db297fa3fa52ab))
* Added a quick shortcut menu to section headings in the redesigned Home. ([2d7dad7](https://github.com/oneulddu/Retrine/commit/2d7dad7138af6418a9e656cd02612fb28a18c0d0))
* Expanded detailed layout and control options for the landscape mode player ([b2f66a4](https://github.com/oneulddu/Retrine/commit/b2f66a48120cab0867a62f44c049eed325ae55df))
* Added a learning display mode for word-by-word lyric meaning and pronunciation ([a083fed](https://github.com/oneulddu/Retrine/commit/a083fed49345f281ccdb90bda41455b7e70837a5))
* Fixed color input flickering and improved fading in top search results ([#233](https://github.com/oneulddu/Retrine/issues/233)) ([69c9239](https://github.com/oneulddu/Retrine/commit/69c9239dbeb992b19966440ff368d01353912614))
* Added support for setting local artist profile photos and videos per account. ([#237](https://github.com/oneulddu/Retrine/issues/237)) ([449aab2](https://github.com/oneulddu/Retrine/commit/449aab2212f3bae4ebeb398239e537c78ddc10d6))
* Added customization for queue addition notifications ([#230](https://github.com/oneulddu/Retrine/issues/230)) ([c096484](https://github.com/oneulddu/Retrine/commit/c096484b733bf343f9689ff0f4483be02fb49856))
* Added light theme and artwork tint custom theme system ([75a4527](https://github.com/oneulddu/Retrine/commit/75a45273467ff80f8bfda602aa7d5c64f7cf20a4))
* Added countdown display for unreleased albums ([cab356e](https://github.com/oneulddu/Retrine/commit/cab356e30eb6e149f8ef87a6247a484d09b3b605))
* Clear unused ShaderPort preparation cache when entering the background ([4a32558](https://github.com/oneulddu/Retrine/commit/4a325588ca604d560b1397db1abdbbe53a0670f8))
* Added the ability to set local custom cover photos for library folders. ([797d442](https://github.com/oneulddu/Retrine/commit/797d4423cff058a368c13820f34968eee39fa172))
* Added shader HDR (EDR) brightness expansion and shader options around the tab bar ([295944f](https://github.com/oneulddu/Retrine/commit/295944f6dfaed4f6541b9e89afc998bbba3af229))
* Distinguish composite disabled trait of hidden UIControls in SGRSourceEnabled ([de34883](https://github.com/oneulddu/Retrine/commit/de34883933c6a1f1b523a157594dba55560f2739))
* Added an option to suggest reporting a bug after taking a screenshot or screen recording ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([88624b5](https://github.com/oneulddu/Retrine/commit/88624b5879ba224683fa02a9a8fbec8ecdad8488))
* Support for linking and playing custom music videos with streaming and local audio. ([#229](https://github.com/oneulddu/Retrine/issues/229)) ([dd3b6fe](https://github.com/oneulddu/Retrine/commit/dd3b6fe28d1ec6788d044a3efd393b90f2e0897b))
* Protected against empty sleep timer URIs and improved the queue sleep menu. ([3e3a7f0](https://github.com/oneulddu/Retrine/commit/3e3a7f0a60976143a46dc5c1d81990bf887a8a6f))
* Separated artist discography large cover shelves and separated artwork source priorities. ([28bd551](https://github.com/oneulddu/Retrine/commit/28bd551f873eda12e73e91cfb8d1ad2343e7284e))
* Enhanced sorting, search, and multi-selection for artist's liked songs ([7a84692](https://github.com/oneulddu/Retrine/commit/7a846927d56a81d3eb7efa343486fb919bd1a800))
* Hid the top play button in liked songs by artist. ([#240](https://github.com/oneulddu/Retrine/issues/240)) ([c802cd5](https://github.com/oneulddu/Retrine/commit/c802cd5e98094ebaf5a9fa779c9637dce9eb5be8))
* Added search options for album/EP track titles and contributing artists. ([#232](https://github.com/oneulddu/Retrine/issues/232)) ([f6d4665](https://github.com/oneulddu/Retrine/commit/f6d4665525f206606a226f1cb54dc1f9edea6f97))
* Added search support to the app icon selection screen ([4da9c51](https://github.com/oneulddu/Retrine/commit/4da9c513897d7c067601a7be359fa543142a6cdd))
* Add diagnostic ring buffer for anonymous playback state transitions ([7c84533](https://github.com/oneulddu/Retrine/commit/7c84533a1ccf9686c7742d0e5c37ff3c0332a311))
* Added common motion and haptic feedback policies for the redesigned UI ([542d672](https://github.com/oneulddu/Retrine/commit/542d672743574af1fbb488c14fae89cc75fef036))
* Fixed artwork flickering when swiping the redesigned mini player ([#234](https://github.com/oneulddu/Retrine/issues/234)) ([29b0c6e](https://github.com/oneulddu/Retrine/commit/29b0c6ee7125db1530c3f3c61bb299fd734a2648))
* Redesigned podcast page; added episode sheet and controls ([49f11c1](https://github.com/oneulddu/Retrine/commit/49f11c144d873c6be88886cd4855035937b05a2d))
* Added support for animated hero artwork on redesigned playlists ([6e276ef](https://github.com/oneulddu/Retrine/commit/6e276ef727c7955c8b2a1191198fe2254b2d2e6d))
* Added instant pull-to-search feature for liked songs ([73994c3](https://github.com/oneulddu/Retrine/commit/73994c32d5b7a3923c91a57414eb1696a5b016b1))
* Added an integrated management screen for custom album covers and logos, and a local design effect editor. ([c12b492](https://github.com/oneulddu/Retrine/commit/c12b492adbaafd3f16285126140cdf6c572a9142))
* Fixed an issue where the page background z-order shifted when inserting a compact title. ([71159c5](https://github.com/oneulddu/Retrine/commit/71159c522aaa032b1dee5938c732cf53189f6350))
* Fixed the overlap between the static cover and title in the playlist card layout. ([#239](https://github.com/oneulddu/Retrine/issues/239)) ([f4e8767](https://github.com/oneulddu/Retrine/commit/f4e87675fbafa577b9d506ad1247f2d9650125c4))
* Pull-to-search in playlists and refined album and playlist details. ([c590915](https://github.com/oneulddu/Retrine/commit/c590915744d6bd3d73ac894f3832bb0b42360d8b))
* Player panel transition cancellation, context control, and track motion improvements ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([d2a5c67](https://github.com/oneulddu/Retrine/commit/d2a5c6724a051f0c7b588cb79b7ded6d0263ae2b))
* Added flowing background for Home and Library, and Blue Glass style for Liked Songs ([20311a1](https://github.com/oneulddu/Retrine/commit/20311a1970d7cdd6cdc8216f8386a0534962cd67))

### Performance

* Removed hot path allocations and observer lookups for PlayerState location reporting ([e595fd4](https://github.com/oneulddu/Retrine/commit/e595fd48ed3047926ba7390e183156a64d4650cf))

## [1.0.3-beta.1](https://github.com/oneulddu/Retrine/compare/v1.0.2...v1.0.3-beta.1) (2026-12-17)


### Features

* 가사 발음 표시·위치 프리셋·무가사 복구·통합 패널 추가 ([67a04e8](https://github.com/oneulddu/Retrine/commit/67a04e83bdf1b770b04807b94435657efe347ac7))
* 가사 전환 시간과 음절 움직임을 재생에 맞춰 조절 ([8904d50](https://github.com/oneulddu/Retrine/commit/8904d503388c8e87e731eec40a432b1d63dffc63))
* 검색 상단 결과 색상 반영·입력 추천·상단 결과 카드 개선 ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([d812a08](https://github.com/oneulddu/Retrine/commit/d812a08eb3c51529245b6d5fc05ac59682223200))
* 검색 탐색 화면 일반·강조 카테고리 카드 구분 ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([fa0bfda](https://github.com/oneulddu/Retrine/commit/fa0bfda3f567c1a7c359fad0cd94c08bb0e67bca))
* 대기열 검색·현재 위치 복귀·드래그 병합 및 메뉴 상태 보존 ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([f6e5659](https://github.com/oneulddu/Retrine/commit/f6e56590b1ea1ca73863e5723ffcab2598598a2e))
* 대기열 작업 알림을 공통 글래스 HUD로 통합 ([1d98380](https://github.com/oneulddu/Retrine/commit/1d98380ce05a95198c258484665c236d96afbc31))
* 모든 잠금 화면 아트워크 모드에서 원본 위젯 커버 유지 지원 ([5d207bc](https://github.com/oneulddu/Retrine/commit/5d207bc4f16450bbea0e815e7a1975f8aa2bba04))
* 상세 화면 축소 내비게이션 전환과 풀스크린 커버 dissolve·가독성 통일 ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([1e944a5](https://github.com/oneulddu/Retrine/commit/1e944a52bf324ff2c5f7932a5406d1932b43f57e))
* 아티스트 강조 카드에 페이지 색상 반영과 공유 아이콘 정렬 개선 ([#227](https://github.com/oneulddu/Retrine/issues/227)) ([7cf76f9](https://github.com/oneulddu/Retrine/commit/7cf76f9d49018985869d497af0805720fd6ff65b))
* 아티스트 헤더 비율·밝은 글래스 컨트롤·배치 개선 ([#227](https://github.com/oneulddu/Retrine/issues/227)) ([188a628](https://github.com/oneulddu/Retrine/commit/188a6281226bedf78d9ff8741d53c345e21bb17f))
* 재생 중인 곡 표시를 5-바 중앙 대칭 파형 애니메이션으로 개선 ([#221](https://github.com/oneulddu/Retrine/issues/221)) ([b2d4d92](https://github.com/oneulddu/Retrine/commit/b2d4d92f4b012a91fb9488dda764dc93bf483103))
* 좋아요 표시한 곡의 보관함 표지와 상세 배경 통일 ([1e4a160](https://github.com/oneulddu/Retrine/commit/1e4a1604bf12941c0bba9ce19159a9f8a2e99c0d))
* 탭 바 햅틱·검색 탭 자동 키보드·하단 블러/페이드 조절 추가 ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([d90406f](https://github.com/oneulddu/Retrine/commit/d90406fcecddabdf01ea35a0c02345bdb3ad4bab))
* 헤더 액션 버튼 플랫·글래스 선택 옵션 및 저장 아이콘 개선 ([#223](https://github.com/oneulddu/Retrine/issues/223)) ([ee11fbf](https://github.com/oneulddu/Retrine/commit/ee11fbfe5fbc3178708354563de337af71948f7b))
* 홈 선반 헤더 정렬과 보관함 고정 영역·메타데이터 통일 ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([9f30538](https://github.com/oneulddu/Retrine/commit/9f30538830c2d470263ec3fc7efb1ee3a9e95a12))
* 홈 추천 카드의 정보 위계와 배경색 전환 개선 ([f6f4694](https://github.com/oneulddu/Retrine/commit/f6f46945a6bb4451f3364588f2f21cfdab99faf6))


### Fixes

* LRC 변경 시 가사 소스 오퍼 캐시 무효화 ([#228](https://github.com/oneulddu/Retrine/issues/228)) ([5f1937b](https://github.com/oneulddu/Retrine/commit/5f1937b9ea8c4e8c0fcface2836f5e4ed1242898))
* LRC 오프셋과 다중 타임스탬프를 정확히 반영 ([2a74bfe](https://github.com/oneulddu/Retrine/commit/2a74bfef3641fd5b8000c0b7aadd2a65bf64b6cb))
* 가사 전환 스프링·복귀 모션 통합·터치다운·스크롤 시간 표시 개선 ([0c9b215](https://github.com/oneulddu/Retrine/commit/0c9b2152e0d3a73b3577757fa3a797f417b2fc8e))
* 가사 캐시에서 오래 사용하지 않은 항목만 제거 ([05f6cc0](https://github.com/oneulddu/Retrine/commit/05f6cc0940cac72f9c57b996546e81d828586e9b))
* 가사 프로바이더 미러 폴백·자동 워드싱크·상태 복구·매칭 개선 ([eeb18e5](https://github.com/oneulddu/Retrine/commit/eeb18e50887dc6727be15f136abde4fa98a2c0f6))
* 가사·번역 엔진 음절 발음 정렬·쿼리 완화·품질·캐시 개선 ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([0bec84b](https://github.com/oneulddu/Retrine/commit/0bec84b836682b5f78e68aed29c5ab2a291b15e7))
* 녹음과 원문이 일치하는 단어 싱크만 적용 ([a908679](https://github.com/oneulddu/Retrine/commit/a9086798316f51a146c1bb804ddf804cc58d7c28))
* 대기열 열람 중 곡 전환 시 스크롤 위치 보존 ([f19153a](https://github.com/oneulddu/Retrine/commit/f19153afd8a8455d672e10e1269a4b51e91469a3))
* 미니플레이어 전환 취소 시 탭 바 복원과 곡 스와이프 동기화 ([0a08d28](https://github.com/oneulddu/Retrine/commit/0a08d282952739b9dd6a47ee21dcacd86bacb9d4))
* 번역 결과와 모델 목록을 LRU로 관리 ([e13f372](https://github.com/oneulddu/Retrine/commit/e13f372ad8a0d635fcd2f1f717f753cecba97b61))
* 번역 줄 수가 다른 구간만 나눠 복구 ([8652e39](https://github.com/oneulddu/Retrine/commit/8652e39e7d68bbf573fda4c7d0fea17d0f5fd7a2))
* 아티스트 Apple Music 히어로 매칭·초기 로딩 및 색상 정합성 수정 ([#227](https://github.com/oneulddu/Retrine/issues/227)) ([98e5f31](https://github.com/oneulddu/Retrine/commit/98e5f31e5d3f08119f5edaa57680ddf84717d087))
* 앨범 풀스크린 커버 하단 dissolve 및 스크림 경계 개선 ([607c689](https://github.com/oneulddu/Retrine/commit/607c6898429f24ae9fb37afc8df5171f393a3d12))
* 앨범 헤더 간소화 메타데이터 및 Apple Music 장르 표시 추가 ([#222](https://github.com/oneulddu/Retrine/issues/222)) ([28567f8](https://github.com/oneulddu/Retrine/commit/28567f8af67a9432e62f805503d50a5616ab72eb))
* 오프라인 백업 트랙 수·표시 및 가사 다운로드 멈춤 수정 ([#226](https://github.com/oneulddu/Retrine/issues/226)) ([cf278a6](https://github.com/oneulddu/Retrine/commit/cf278a6e267efe2b8c96d07359d4b56f6599025c))
* 재설계 앨범 설명 진입·리로드 시 깜빡임 수정 ([#225](https://github.com/oneulddu/Retrine/issues/225)) ([9484404](https://github.com/oneulddu/Retrine/commit/94844044eef863b46a20c0da391e25bb39082fd1))
* 플레이리스트 칩 행 음영·스와이프 차단 및 상단 자동 당김 수정 ([#210](https://github.com/oneulddu/Retrine/issues/210)) ([6dea105](https://github.com/oneulddu/Retrine/commit/6dea105e70425e67bf9566fb65e7bc556c12b871))
* 플레이리스트 헤더 축소 시 배경·칩 깜빡임 수정 ([#210](https://github.com/oneulddu/Retrine/issues/210)) ([289a07e](https://github.com/oneulddu/Retrine/commit/289a07e0b1a50b07f4fab85970c8b0f59a6cb996))
* 플레이어 배경 깜빡임·스크러버 겹침·가사 기준선 어긋남 수정 ([0760614](https://github.com/oneulddu/Retrine/commit/076061417c5b8e382994eb73242caee9259742cf))
* 플레이어 전환·가로 가사·스크러버·트랙 모션 정합성 개선 ([b3c84ee](https://github.com/oneulddu/Retrine/commit/b3c84ee029a78f322cbc4045e00331fb36c6026b))
* 혼합 가사의 번역 언어 판별 개선 ([ed4ac5c](https://github.com/oneulddu/Retrine/commit/ed4ac5cd9c6e746767f1dc9d6a7becdccc31d1cc))


### Chores

* 베타 프리릴리스 안내 추가 및 1.0.3-beta.1 전환 ([223e91e](https://github.com/oneulddu/Retrine/commit/223e91e8cd755dd08937d2bac3242c65de385710))

<!-- en -->
**English**

### Features

* Added lyric pronunciation display, position presets, no-lyrics recovery, and an integrated panel. ([67a04e8](https://github.com/oneulddu/Retrine/commit/67a04e83bdf1b770b04807b94435657efe347ac7))
* Adjusted lyric transition timing and syllable movements to match playback ([8904d50](https://github.com/oneulddu/Retrine/commit/8904d503388c8e87e731eec40a432b1d63dffc63))
* Applied colors to top search results, input suggestions, and improved top result cards. ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([d812a08](https://github.com/oneulddu/Retrine/commit/d812a08eb3c51529245b6d5fc05ac59682223200))
* Differentiated standard and highlighted category cards on the search explore screen ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([fa0bfda](https://github.com/oneulddu/Retrine/commit/fa0bfda3f567c1a7c359fad0cd94c08bb0e67bca))
* Queue search, return to current position, drag merge, and menu state preservation ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([f6e5659](https://github.com/oneulddu/Retrine/commit/f6e56590b1ea1ca73863e5723ffcab2598598a2e))
* Consolidated queued task notifications into the common glass HUD ([1d98380](https://github.com/oneulddu/Retrine/commit/1d98380ce05a95198c258484665c236d96afbc31))
* Support for retaining the original widget cover in all lock screen artwork modes ([5d207bc](https://github.com/oneulddu/Retrine/commit/5d207bc4f16450bbea0e815e7a1975f8aa2bba04))
* Detail view collapse navigation transition, fullscreen cover dissolve, and unified readability ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([1e944a5](https://github.com/oneulddu/Retrine/commit/1e944a52bf324ff2c5f7932a5406d1932b43f57e))
* Applied page colors to artist highlight cards and improved share icon alignment ([#227](https://github.com/oneulddu/Retrine/issues/227)) ([7cf76f9](https://github.com/oneulddu/Retrine/commit/7cf76f9d49018985869d497af0805720fd6ff65b))
* Improved artist header proportions, light glass controls, and layout ([#227](https://github.com/oneulddu/Retrine/issues/227)) ([188a628](https://github.com/oneulddu/Retrine/commit/188a6281226bedf78d9ff8741d53c345e21bb17f))
* Improved the now playing indicator with a 5-bar center-symmetric waveform animation ([#221](https://github.com/oneulddu/Retrine/issues/221)) ([b2d4d92](https://github.com/oneulddu/Retrine/commit/b2d4d92f4b012a91fb9488dda764dc93bf483103))
* Unified the library cover and detail background for liked songs ([1e4a160](https://github.com/oneulddu/Retrine/commit/1e4a1604bf12941c0bba9ce19159a9f8a2e99c0d))
* Added tab bar haptics, automatic keyboard on the search tab, and bottom blur/fade adjustments. ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([d90406f](https://github.com/oneulddu/Retrine/commit/d90406fcecddabdf01ea35a0c02345bdb3ad4bab))
* Added flat/glass style options for header action buttons and improved the save icon. ([#223](https://github.com/oneulddu/Retrine/issues/223)) ([ee11fbf](https://github.com/oneulddu/Retrine/commit/ee11fbfe5fbc3178708354563de337af71948f7b))
* Aligned home shelf headers and standardized library pinned areas and metadata ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([9f30538](https://github.com/oneulddu/Retrine/commit/9f30538830c2d470263ec3fc7efb1ee3a9e95a12))
* Improved the information hierarchy and background color transitions for Home recommendation cards ([f6f4694](https://github.com/oneulddu/Retrine/commit/f6f46945a6bb4451f3364588f2f21cfdab99faf6))

### Fixes

* Invalidate lyrics source offer cache when LRC changes ([#228](https://github.com/oneulddu/Retrine/issues/228)) ([5f1937b](https://github.com/oneulddu/Retrine/commit/5f1937b9ea8c4e8c0fcface2836f5e4ed1242898))
* Accurately reflect LRC offsets and multiple timestamps ([2a74bfe](https://github.com/oneulddu/Retrine/commit/2a74bfef3641fd5b8000c0b7aadd2a65bf64b6cb))
* Improved lyrics transition spring, return motion integration, touchdown, and scroll time display ([0c9b215](https://github.com/oneulddu/Retrine/commit/0c9b2152e0d3a73b3577757fa3a797f417b2fc8e))
* Remove only least recently used items from the lyrics cache ([05f6cc0](https://github.com/oneulddu/Retrine/commit/05f6cc0940cac72f9c57b996546e81d828586e9b))
* Lyrics provider mirror fallback, automatic word-sync, state recovery, and matching improvements ([eeb18e5](https://github.com/oneulddu/Retrine/commit/eeb18e50887dc6727be15f136abde4fa98a2c0f6))
* Improved lyrics and translation engine syllable pronunciation alignment, query relaxation, quality, and caching ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([0bec84b](https://github.com/oneulddu/Retrine/commit/0bec84b836682b5f78e68aed29c5ab2a291b15e7))
* Apply word sync only when recording matches original text ([a908679](https://github.com/oneulddu/Retrine/commit/a9086798316f51a146c1bb804ddf804cc58d7c28))
* Preserve scroll position when switching tracks while viewing the queue ([f19153a](https://github.com/oneulddu/Retrine/commit/f19153afd8a8455d672e10e1269a4b51e91469a3))
* Restored tab bar and synced track swiping when canceling mini-player transition ([0a08d28](https://github.com/oneulddu/Retrine/commit/0a08d282952739b9dd6a47ee21dcacd86bacb9d4))
* Manage translation results and model lists using LRU ([e13f372](https://github.com/oneulddu/Retrine/commit/e13f372ad8a0d635fcd2f1f717f753cecba97b61))
* Split and recover only segments with differing translation line counts ([8652e39](https://github.com/oneulddu/Retrine/commit/8652e39e7d68bbf573fda4c7d0fea17d0f5fd7a2))
* Fixed artist Apple Music hero matching, initial loading, and color consistency. ([#227](https://github.com/oneulddu/Retrine/issues/227)) ([98e5f31](https://github.com/oneulddu/Retrine/commit/98e5f31e5d3f08119f5edaa57680ddf84717d087))
* Improved the bottom dissolve and scrim boundaries on full-screen album covers. ([607c689](https://github.com/oneulddu/Retrine/commit/607c6898429f24ae9fb37afc8df5171f393a3d12))
* Added simplified metadata and Apple Music genre display to the album header ([#222](https://github.com/oneulddu/Retrine/issues/222)) ([28567f8](https://github.com/oneulddu/Retrine/commit/28567f8af67a9432e62f805503d50a5616ab72eb))
* Fixed offline backup track count and display, and lyrics download freezing ([#226](https://github.com/oneulddu/Retrine/issues/226)) ([cf278a6](https://github.com/oneulddu/Retrine/commit/cf278a6e267efe2b8c96d07359d4b56f6599025c))
* Fixed flickering when entering or reloading the redesigned album description. ([#225](https://github.com/oneulddu/Retrine/issues/225)) ([9484404](https://github.com/oneulddu/Retrine/commit/94844044eef863b46a20c0da391e25bb39082fd1))
* Fixed playlist chip row shading, swipe blocking, and auto-pull to top ([#210](https://github.com/oneulddu/Retrine/issues/210)) ([6dea105](https://github.com/oneulddu/Retrine/commit/6dea105e70425e67bf9566fb65e7bc556c12b871))
* Fixed background and chip flickering when collapsing the playlist header. ([#210](https://github.com/oneulddu/Retrine/issues/210)) ([289a07e](https://github.com/oneulddu/Retrine/commit/289a07e0b1a50b07f4fab85970c8b0f59a6cb996))
* Fixed player background flickering, scrubber overlap, and lyrics baseline misalignment. ([0760614](https://github.com/oneulddu/Retrine/commit/076061417c5b8e382994eb73242caee9259742cf))
* Improved consistency for player transitions, horizontal lyrics, scrubber, and track motion ([b3c84ee](https://github.com/oneulddu/Retrine/commit/b3c84ee029a78f322cbc4045e00331fb36c6026b))
* Improve translation language detection for mixed lyrics ([ed4ac5c](https://github.com/oneulddu/Retrine/commit/ed4ac5cd9c6e746767f1dc9d6a7becdccc31d1cc))

### Chores

* Added beta pre-release notice and switched to 1.0.3-beta.1 ([223e91e](https://github.com/oneulddu/Retrine/commit/223e91e8cd755dd08937d2bac3242c65de385710))

## [1.0.2](https://github.com/oneulddu/Retrine/compare/v1.0.2-beta.5...v1.0.2) (2026-12-17)


### Fixes

* Pixie Manager 1.5 오프라인 백업·가사 기능 이식 ([4e96c9e](https://github.com/oneulddu/Retrine/commit/4e96c9ecd0a46a3ea093cc98e9969a49dbf990c1))
* Spotify 9.2.6 플레이리스트 스크롤 네비게이션 재생 버튼 숨김 ([#217](https://github.com/oneulddu/Retrine/issues/217)) ([0370b0b](https://github.com/oneulddu/Retrine/commit/0370b0b5fdaaf9694b256288729d8cb65e716757))
* 가사 프로바이더 오류 수정·Open Lyrics 추가 및 병렬 기본값 개편 ([fd47ecc](https://github.com/oneulddu/Retrine/commit/fd47ecc32f9bb9235a3cc7a7481ff370bf5280b8))
* 기본 셰이더 팩 번들링 및 레거시 셰이더 경로·폰트 호환 추가 ([89997b6](https://github.com/oneulddu/Retrine/commit/89997b6d66a65cfb26e15d7361d921585eb7ff8e))
* 라이브러리 필터 칩 아래 정렬 행 겹침 수정 ([#213](https://github.com/oneulddu/Retrine/issues/213)) ([481b8db](https://github.com/oneulddu/Retrine/commit/481b8db43e8ab2c3c95f55b99537e3db7e42cee9))
* 메뉴 동작 직후 재탭 시 기본 시트 누출 방지 ([#210](https://github.com/oneulddu/Retrine/issues/210)) ([6f5ec28](https://github.com/oneulddu/Retrine/commit/6f5ec28ebcfe0139c71cb1ba8a712db449a964cc))
* 비디오 우선 플레이스홀더 커버에서 가사 열림 및 미리보기 겹침 수정 ([073104a](https://github.com/oneulddu/Retrine/commit/073104a44ac8f9ee6f7d5a105b53fb2b89903141))
* 앨범·플레이리스트 재생 곡 페이지 색상 토글 추가 ([#219](https://github.com/oneulddu/Retrine/issues/219)) ([f66173c](https://github.com/oneulddu/Retrine/commit/f66173cf06974f47647bb8a061f10e9164a5e5a3))
* 잠금 화면 카드 피커에 WebKit 성능 안내 추가 ([1656038](https://github.com/oneulddu/Retrine/commit/16560388fce96694e5c399bd9e881b495c024dde))
* 재설계 앨범 설명 사전 로드 및 인라인 더 보기 표시 추가 ([#220](https://github.com/oneulddu/Retrine/issues/220)) ([186cfc4](https://github.com/oneulddu/Retrine/commit/186cfc44a16b330205eaf0ae77e7a5152e7f4329))
* 저장된 움직이는 앨범 커버 재진입 시 점프 방지 ([#187](https://github.com/oneulddu/Retrine/issues/187)) ([074c5aa](https://github.com/oneulddu/Retrine/commit/074c5aa1ed6521cbd68a414269d88c2e6de66890))
* 좋아요한 곡 다중 선택 및 아티스트별 전체 크레딧 표시 ([#215](https://github.com/oneulddu/Retrine/issues/215)) ([e15e928](https://github.com/oneulddu/Retrine/commit/e15e928270e521d1565f56a3d973c644e8057e20))
* 플레이어 더보기 시트 채택 실패 및 이중 메뉴 회귀 수정 ([de07772](https://github.com/oneulddu/Retrine/commit/de0777275f47b77199ff488e003015b70c776c91))
* 플레이어 배지 숨김 시 아티스트 라벨 좌측 이중 이동 수정 ([19f2d79](https://github.com/oneulddu/Retrine/commit/19f2d79ae1ae162a1df5b84000f0272222b8f683))
* 플레이어 스와이프 정지·아티스트 시트·미니플레이어·스킵 수정 ([#213](https://github.com/oneulddu/Retrine/issues/213), [#214](https://github.com/oneulddu/Retrine/issues/214)) ([ef4ab72](https://github.com/oneulddu/Retrine/commit/ef4ab7294f9551b656708fe9a2cefe703b1bdfc4))
* 한국어 기본 가사 소스에서 ALSong 제외 ([b5b55c1](https://github.com/oneulddu/Retrine/commit/b5b55c14179944c0a3b03dabce8affa362d7478b))
* 헤더 더보기 버튼 지연 마운트 시 플레이어 메뉴 동작 유실 수정 ([9b63611](https://github.com/oneulddu/Retrine/commit/9b6361150bc0f9fa7f4376c55c5759c79eeaf25d))


### Chores

* 1.0.2 정식 출시 ([5db725f](https://github.com/oneulddu/Retrine/commit/5db725fb8b1f402862d2617b8ec63c49c663501f))

<!-- en -->
**English**

### Fixes

* Ported offline backup and lyrics features from Pixie Manager 1.5 ([4e96c9e](https://github.com/oneulddu/Retrine/commit/4e96c9ecd0a46a3ea093cc98e9969a49dbf990c1))
* Hide playlist scroll navigation play button for Spotify 9.2.6 ([#217](https://github.com/oneulddu/Retrine/issues/217)) ([0370b0b](https://github.com/oneulddu/Retrine/commit/0370b0b5fdaaf9694b256288729d8cb65e716757))
* Fixed lyric provider errors, added Open Lyrics, and revamped parallel defaults ([fd47ecc](https://github.com/oneulddu/Retrine/commit/fd47ecc32f9bb9235a3cc7a7481ff370bf5280b8))
* Bundled default shader pack and added legacy shader path and font compatibility ([89997b6](https://github.com/oneulddu/Retrine/commit/89997b6d66a65cfb26e15d7361d921585eb7ff8e))
* Fixed sort row overlap below library filter chips ([#213](https://github.com/oneulddu/Retrine/issues/213)) ([481b8db](https://github.com/oneulddu/Retrine/commit/481b8db43e8ab2c3c95f55b99537e3db7e42cee9))
* Prevented underlying sheet leak when re-tapping immediately after a menu action ([#210](https://github.com/oneulddu/Retrine/issues/210)) ([6f5ec28](https://github.com/oneulddu/Retrine/commit/6f5ec28ebcfe0139c71cb1ba8a712db449a964cc))
* Fixed lyrics opening and preview overlapping on video-priority placeholder covers ([073104a](https://github.com/oneulddu/Retrine/commit/073104a44ac8f9ee6f7d5a105b53fb2b89903141))
* Added a color toggle for the album/playlist now playing page ([#219](https://github.com/oneulddu/Retrine/issues/219)) ([f66173c](https://github.com/oneulddu/Retrine/commit/f66173cf06974f47647bb8a061f10e9164a5e5a3))
* Added WebKit performance notice to the lock screen card picker ([1656038](https://github.com/oneulddu/Retrine/commit/16560388fce96694e5c399bd9e881b495c024dde))
* Added preloading and inline 'see more' display for redesigned album descriptions ([#220](https://github.com/oneulddu/Retrine/issues/220)) ([186cfc4](https://github.com/oneulddu/Retrine/commit/186cfc44a16b330205eaf0ae77e7a5152e7f4329))
* Prevent jumping when re-entering saved animated album covers ([#187](https://github.com/oneulddu/Retrine/issues/187)) ([074c5aa](https://github.com/oneulddu/Retrine/commit/074c5aa1ed6521cbd68a414269d88c2e6de66890))
* Multi-select liked songs and display full credits by artist ([#215](https://github.com/oneulddu/Retrine/issues/215)) ([e15e928](https://github.com/oneulddu/Retrine/commit/e15e928270e521d1565f56a3d973c644e8057e20))
* Fixed player more sheet adoption failure and duplicate menu regression ([de07772](https://github.com/oneulddu/Retrine/commit/de0777275f47b77199ff488e003015b70c776c91))
* Fixed artist label shifting left twice when hiding player badge ([19f2d79](https://github.com/oneulddu/Retrine/commit/19f2d79ae1ae162a1df5b84000f0272222b8f683))
* Fixed player swipe-to-stop, artist sheet, mini-player, and skipping ([#213](https://github.com/oneulddu/Retrine/issues/213), [#214](https://github.com/oneulddu/Retrine/issues/214)) ([ef4ab72](https://github.com/oneulddu/Retrine/commit/ef4ab7294f9551b656708fe9a2cefe703b1bdfc4))
* Exclude ALSong from default Korean lyrics sources ([b5b55c1](https://github.com/oneulddu/Retrine/commit/b5b55c14179944c0a3b03dabce8affa362d7478b))
* Fixed player menu action loss during delayed mounting of the header More button ([9b63611](https://github.com/oneulddu/Retrine/commit/9b6361150bc0f9fa7f4376c55c5759c79eeaf25d))

### Chores

* 1.0.2 official release ([5db725f](https://github.com/oneulddu/Retrine/commit/5db725fb8b1f402862d2617b8ec63c49c663501f))

## [1.0.2-beta.5](https://github.com/oneulddu/Retrine/compare/v1.0.2-beta.4...v1.0.2-beta.5) (2026-12-15)


### Fixes

* Clover 렌더링 최적화 및 잠금 화면·가사·패닉 버그 수정 ([9530fac](https://github.com/oneulddu/Retrine/commit/9530fac96c155884b656ebcbbe0ea3eab2530568))
* Clover 셰이더 네이티브 통합 및 5개 언어 로컬라이제이션 추가 ([43bd68a](https://github.com/oneulddu/Retrine/commit/43bd68a2741f2ab9fa4de06d9c5920645b588cca))
* Pixie 취소 차단·큐 고착, 셰이더 가사 복구 및 WireGuard 재시작 수정 ([3f70686](https://github.com/oneulddu/Retrine/commit/3f706867bc32213dfdcf7116602a4e3dc583b940))
* Song DNA 역스크롤 글리치와 스크롤 인디케이터 떨림 수정 ([#211](https://github.com/oneulddu/Retrine/issues/211)) ([cbcb632](https://github.com/oneulddu/Retrine/commit/cbcb632ba793fe94c4444a24fd1961b13a0b6f54))
* 앨범 배지 레이아웃 범위 제한으로 재생 바 간격 회귀 수정 ([7656da0](https://github.com/oneulddu/Retrine/commit/7656da0b15a6c477a80ee223ba11b49ae616d7f0))
* 앨범 트랙 행 다운로드 배지와 아티스트명 겹침 수정 ([#210](https://github.com/oneulddu/Retrine/issues/210)) ([44a5ff6](https://github.com/oneulddu/Retrine/commit/44a5ff601ef47569edd69940b152db109f4cbb15))
* 움직이는 앨범 커버 진입 시 검은 화면·점프 수정 ([#187](https://github.com/oneulddu/Retrine/issues/187)) ([c34c2cd](https://github.com/oneulddu/Retrine/commit/c34c2cd4bc1391f2a08c49f232a92e4b4bf7beca))
* 일시정지 중 Clover 탐색 갱신 및 가사 표시 전환 복구 ([6aaf556](https://github.com/oneulddu/Retrine/commit/6aaf5560c7c457fe8f57df9b250072961bde71c6))
* 잠금화면 가사·노래방·움직이는 아트워크·Liveprog 안정성 및 배터리 개선 ([22b00db](https://github.com/oneulddu/Retrine/commit/22b00dbf17cfeff575b7f7af8629025b98b51d26))
* 재설계 메뉴 액션 실행 후 기존 Spotify 시트 재노출 방지 ([#210](https://github.com/oneulddu/Retrine/issues/210)) ([cc2eb5d](https://github.com/oneulddu/Retrine/commit/cc2eb5d26545c2529b350f44aaca86564ea8944c))
* 중국어 간체 Safari 호환 로캘과 Pixie 표기 보완 ([#212](https://github.com/oneulddu/Retrine/issues/212)) ([c2c7d93](https://github.com/oneulddu/Retrine/commit/c2c7d93a6f3de8554866d65a3977d7b637bd861b)), closes [#207](https://github.com/oneulddu/Retrine/issues/207)
* 중국어 간체(zh-Hans) UI·설정 로컬라이제이션 추가 ([#212](https://github.com/oneulddu/Retrine/issues/212)) ([673bf77](https://github.com/oneulddu/Retrine/commit/673bf77adaad9b4eec3a89c8dc8dc4a084b6128b))
* 컨텍스트 메뉴 시트 가로채기·누수 수정 및 재생 바·큐 탐색 최적화 ([e9b76ab](https://github.com/oneulddu/Retrine/commit/e9b76abcf1afe59f894944f755bc1e025f09fe9e))
* 탭바 검색 서클 탭 확장 시 프레스 확대 겹침 수정 ([0b1b6ce](https://github.com/oneulddu/Retrine/commit/0b1b6ce1967f07aa233393e5ed302e1308041925))
* 플레이리스트·앨범·아티스트·검색 및 애니메이션 커버 결함 수정 ([a069422](https://github.com/oneulddu/Retrine/commit/a06942212d5d8ac18b295f4c974ab3f60f727634))

<!-- en -->
**English**

### Fixes

* Optimized Clover rendering and fixed lock screen, lyrics, and panic bugs ([9530fac](https://github.com/oneulddu/Retrine/commit/9530fac96c155884b656ebcbbe0ea3eab2530568))
* Added native Clover shader integration and localization for 5 languages. ([43bd68a](https://github.com/oneulddu/Retrine/commit/43bd68a2741f2ab9fa4de06d9c5920645b588cca))
* Fixed Pixie cancellation blocking, stuck queue, restored shader lyrics, and WireGuard restarts ([3f70686](https://github.com/oneulddu/Retrine/commit/3f706867bc32213dfdcf7116602a4e3dc583b940))
* Fixed reverse scroll glitch and scroll indicator jitter in Song DNA ([#211](https://github.com/oneulddu/Retrine/issues/211)) ([cbcb632](https://github.com/oneulddu/Retrine/commit/cbcb632ba793fe94c4444a24fd1961b13a0b6f54))
* Fixed playback bar spacing regression by constraining album badge layout bounds ([7656da0](https://github.com/oneulddu/Retrine/commit/7656da0b15a6c477a80ee223ba11b49ae616d7f0))
* Fixed overlapping download badge and artist name in album track rows ([#210](https://github.com/oneulddu/Retrine/issues/210)) ([44a5ff6](https://github.com/oneulddu/Retrine/commit/44a5ff601ef47569edd69940b152db109f4cbb15))
* Fixed black screen and jumping when opening animated album covers. ([#187](https://github.com/oneulddu/Retrine/issues/187)) ([c34c2cd](https://github.com/oneulddu/Retrine/commit/c34c2cd4bc1391f2a08c49f232a92e4b4bf7beca))
* Restored Clover seek updates while paused and lyrics display toggling ([6aaf556](https://github.com/oneulddu/Retrine/commit/6aaf5560c7c457fe8f57df9b250072961bde71c6))
* Improved stability and battery performance for lock screen lyrics, karaoke, animated artwork, and Liveprog ([22b00db](https://github.com/oneulddu/Retrine/commit/22b00dbf17cfeff575b7f7af8629025b98b51d26))
* Prevented existing Spotify sheet from reappearing after executing redesigned menu actions ([#210](https://github.com/oneulddu/Retrine/issues/210)) ([cc2eb5d](https://github.com/oneulddu/Retrine/commit/cc2eb5d26545c2529b350f44aaca86564ea8944c))
* Improved Simplified Chinese Safari-compatible locale and Pixie notation ([#212](https://github.com/oneulddu/Retrine/issues/212)) ([c2c7d93](https://github.com/oneulddu/Retrine/commit/c2c7d93a6f3de8554866d65a3977d7b637bd861b)), closes [#207](https://github.com/oneulddu/Retrine/issues/207)
* Added Simplified Chinese (zh-Hans) UI and settings localization ([#212](https://github.com/oneulddu/Retrine/issues/212)) ([673bf77](https://github.com/oneulddu/Retrine/commit/673bf77adaad9b4eec3a89c8dc8dc4a084b6128b))
* Fixed context menu sheet interception and leaks; optimized playback bar and queue navigation ([e9b76ab](https://github.com/oneulddu/Retrine/commit/e9b76abcf1afe59f894944f755bc1e025f09fe9e))
* Fixed press zoom overlapping when expanding the tab bar search circle tab ([0b1b6ce](https://github.com/oneulddu/Retrine/commit/0b1b6ce1967f07aa233393e5ed302e1308041925))
* Fixed issues with playlists, albums, artists, search, and animated covers ([a069422](https://github.com/oneulddu/Retrine/commit/a06942212d5d8ac18b295f4c974ab3f60f727634))

## [1.0.2-beta.4](https://github.com/oneulddu/Retrine/compare/v1.0.2-beta.3...v1.0.2-beta.4) (2026-12-15)


### Fixes

* 노래방에서 48/88.2/96 kHz Spotify 출력 지원 ([5aad0e2](https://github.com/oneulddu/Retrine/commit/5aad0e288aa55f24ccdb658804ae128ae3747734))
* 백엔드 로컬라이제이션 테스트의 구 src 경로 수정 ([#208](https://github.com/oneulddu/Retrine/issues/208)) ([5133f06](https://github.com/oneulddu/Retrine/commit/5133f06d26b1cb862c507ee30605f343e0d799c5))
* 스페인어·베트남어·러시아어 UI·설정 로컬라이제이션 추가 ([#207](https://github.com/oneulddu/Retrine/issues/207)) ([c4bf7e4](https://github.com/oneulddu/Retrine/commit/c4bf7e4458b72edf8a6d5e768295d95c822bad2f))
* 앨범 트랙 행 성인 배지 겹침·공백·위치 뒤바뀜 수정 ([#201](https://github.com/oneulddu/Retrine/issues/201)) ([274c19a](https://github.com/oneulddu/Retrine/commit/274c19a026f85736332274ae2336652bd24a0baa))
* 움직이는 앨범 커버 진입 시 노출·사이징 경합 점프 수정 ([#187](https://github.com/oneulddu/Retrine/issues/187)) ([b3d70a3](https://github.com/oneulddu/Retrine/commit/b3d70a31695d1a16b306d82662d7cbbcd35de694))
* 이슈 번역 스크립트의 구조 HTML 처리와 타임아웃 재시도 추가 ([db1a4f0](https://github.com/oneulddu/Retrine/commit/db1a4f04c2fc79ab88a696bd109300f7d53695a3))
* 재설계 메뉴 지연 요소 완료 보장과 시트 레이아웃 재요청 제한 ([#205](https://github.com/oneulddu/Retrine/issues/205)) ([0de995e](https://github.com/oneulddu/Retrine/commit/0de995ebc4a9b3749b1eadd9582c78351ae4c8dc))
* 재설계 미니 플레이어 착지 핸드오프 깜빡임 수정 ([#203](https://github.com/oneulddu/Retrine/issues/203)) ([bf19790](https://github.com/oneulddu/Retrine/commit/bf19790ec8c973478b1ace88e83b5e1ff34d93df))

<!-- en -->
**English**

### Fixes

* Added support for 48/88.2/96 kHz Spotify output in Karaoke ([5aad0e2](https://github.com/oneulddu/Retrine/commit/5aad0e288aa55f24ccdb658804ae128ae3747734))
* Fix legacy src path in backend localization tests ([#208](https://github.com/oneulddu/Retrine/issues/208)) ([5133f06](https://github.com/oneulddu/Retrine/commit/5133f06d26b1cb862c507ee30605f343e0d799c5))
* Added UI and settings localization for Spanish, Vietnamese, and Russian ([#207](https://github.com/oneulddu/Retrine/issues/207)) ([c4bf7e4](https://github.com/oneulddu/Retrine/commit/c4bf7e4458b72edf8a6d5e768295d95c822bad2f))
* Fixed explicit badge overlapping, spacing, and swapped positioning in album track rows. ([#201](https://github.com/oneulddu/Retrine/issues/201)) ([274c19a](https://github.com/oneulddu/Retrine/commit/274c19a026f85736332274ae2336652bd24a0baa))
* Fixed layout jumping caused by display and sizing race conditions when opening animated album covers. ([#187](https://github.com/oneulddu/Retrine/issues/187)) ([b3d70a3](https://github.com/oneulddu/Retrine/commit/b3d70a31695d1a16b306d82662d7cbbcd35de694))
* Added structured HTML handling and timeout retries to the issue translation script ([db1a4f0](https://github.com/oneulddu/Retrine/commit/db1a4f04c2fc79ab88a696bd109300f7d53695a3))
* Ensured completion of deferred elements in redesigned menus and limited sheet layout re-requests. ([#205](https://github.com/oneulddu/Retrine/issues/205)) ([0de995e](https://github.com/oneulddu/Retrine/commit/0de995ebc4a9b3749b1eadd9582c78351ae4c8dc))
* Fixed flickering during the redesigned mini-player landing handoff. ([#203](https://github.com/oneulddu/Retrine/issues/203)) ([bf19790](https://github.com/oneulddu/Retrine/commit/bf19790ec8c973478b1ace88e83b5e1ff34d93df))

## [1.0.2-beta.3](https://github.com/oneulddu/Retrine/compare/v1.0.2-beta.2...v1.0.2-beta.3) (2026-12-14)


### Features

* **ci:** accept Google Drive links in Build IPA ([#191](https://github.com/oneulddu/Retrine/issues/191)) ([199db4f](https://github.com/oneulddu/Retrine/commit/199db4f45aedbc0306b0d29d6976561853c5368f))


### Fixes

* iOS 26 미만 미니플레이어 펼침 기본값 및 홈 팔로잉 인식 수정 ([#201](https://github.com/oneulddu/Retrine/issues/201)) ([1f08587](https://github.com/oneulddu/Retrine/commit/1f08587fa95e2f0d0b8186d44c1b0d904766d44f))
* 곡·앨범·재생목록 ⋯ 메뉴 숨기기 및 순서 변경 지원 ([#192](https://github.com/oneulddu/Retrine/issues/192)) ([f763aec](https://github.com/oneulddu/Retrine/commit/f763aec7b41a47bd52c553e426abf6d756aa2fef)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 라이브러리 헤더 아이콘 겹침 및 수평 안전 영역 보정 ([#196](https://github.com/oneulddu/Retrine/issues/196)) ([7a4e3ff](https://github.com/oneulddu/Retrine/commit/7a4e3ffec72b01c4f52b8c047491a1b95dbaf44b)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 미캐시 움직이는 앨범 커버 지연 도착 시 헤더 점프 방지 ([#187](https://github.com/oneulddu/Retrine/issues/187)) ([301061a](https://github.com/oneulddu/Retrine/commit/301061ab22192da66b9bfa921a51c91945cbf54a))
* 앨범 헤더 확장 동기화·세로 정적 JPEG 로딩·진입 전환 개선 ([#194](https://github.com/oneulddu/Retrine/issues/194), [#187](https://github.com/oneulddu/Retrine/issues/187)) ([bc05200](https://github.com/oneulddu/Retrine/commit/bc052002bfc7023fd9e4750d2ba7f59c539d625e)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 재설계 미니 플레이어 전환 시 아트워크 깜빡임 수정 ([#200](https://github.com/oneulddu/Retrine/issues/200)) ([f0dd230](https://github.com/oneulddu/Retrine/commit/f0dd230558f78a965776a36b039f60c200e3c5f0))
* 재설계 숨김 가사 카드·가사 소스 반복 재시도 수정 ([#188](https://github.com/oneulddu/Retrine/issues/188), [#199](https://github.com/oneulddu/Retrine/issues/199)) ([3549e9a](https://github.com/oneulddu/Retrine/commit/3549e9a0927d7fe352c1fe68f285404928bf1b92))
* 재설계 플레이어 드래그·탭 닫기 애니메이션 개선 ([#193](https://github.com/oneulddu/Retrine/issues/193)) ([68385cb](https://github.com/oneulddu/Retrine/commit/68385cb81d618375270182b2400cbd603817de6d)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 재설계 플레이어 하단 친구 공유 배지 겹침 수정 ([#197](https://github.com/oneulddu/Retrine/issues/197)) ([b15f72a](https://github.com/oneulddu/Retrine/commit/b15f72a67c8f428805883772265666c2ae595739))


### Performance

* 가라오케 비활성 가사 행 블러 래스터화 캐싱 ([#190](https://github.com/oneulddu/Retrine/issues/190)) ([16125c3](https://github.com/oneulddu/Retrine/commit/16125c3d3003a7a9c776529fd1defe3c19aba4ad)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 가려진 홈 재생 인디케이터·몰입 가사 배경 캡처 중지 ([#190](https://github.com/oneulddu/Retrine/issues/190)) ([6eff0a8](https://github.com/oneulddu/Retrine/commit/6eff0a8c98dca14c1f1e117e557b1dd741f913bf)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)

<!-- en -->
**English**

### Features

* **ci:** Accept Google Drive links in Build IPA ([#191](https://github.com/oneulddu/Retrine/issues/191)) ([199db4f](https://github.com/oneulddu/Retrine/commit/199db4f45aedbc0306b0d29d6976561853c5368f))

### Fixes

* Fixed miniplayer default expanded state and Home Following recognition on iOS below 26 ([#201](https://github.com/oneulddu/Retrine/issues/201)) ([1f08587](https://github.com/oneulddu/Retrine/commit/1f08587fa95e2f0d0b8186d44c1b0d904766d44f))
* Support hiding and reordering the ⋯ menu for songs, albums, and playlists ([#192](https://github.com/oneulddu/Retrine/issues/192)) ([f763aec](https://github.com/oneulddu/Retrine/commit/f763aec7b41a47bd52c553e426abf6d756aa2fef)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Fixed library header icon overlap and adjusted horizontal safe area. ([#196](https://github.com/oneulddu/Retrine/issues/196)) ([7a4e3ff](https://github.com/oneulddu/Retrine/commit/7a4e3ffec72b01c4f52b8c047491a1b95dbaf44b)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Prevent header jumping when uncached animated album covers load with a delay ([#187](https://github.com/oneulddu/Retrine/issues/187)) ([301061a](https://github.com/oneulddu/Retrine/commit/301061ab22192da66b9bfa921a51c91945cbf54a))
* Improved album header expansion synchronization, portrait static JPEG loading, and entry transitions ([#194](https://github.com/oneulddu/Retrine/issues/194), [#187](https://github.com/oneulddu/Retrine/issues/187)) ([bc05200](https://github.com/oneulddu/Retrine/commit/bc052002bfc7023fd9e4750d2ba7f59c539d625e)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Fixed artwork flickering when switching to the redesigned mini player ([#200](https://github.com/oneulddu/Retrine/issues/200)) ([f0dd230](https://github.com/oneulddu/Retrine/commit/f0dd230558f78a965776a36b039f60c200e3c5f0))
* Redesigned hidden lyrics card and fixed repeated lyrics source retries. ([#188](https://github.com/oneulddu/Retrine/issues/188), [#199](https://github.com/oneulddu/Retrine/issues/199)) ([3549e9a](https://github.com/oneulddu/Retrine/commit/3549e9a0927d7fe352c1fe68f285404928bf1b92))
* Improved drag and tap-to-close animations for the redesigned player ([#193](https://github.com/oneulddu/Retrine/issues/193)) ([68385cb](https://github.com/oneulddu/Retrine/commit/68385cb81d618375270182b2400cbd603817de6d)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Fixed friend share badge overlap at the bottom of the redesigned player ([#197](https://github.com/oneulddu/Retrine/issues/197)) ([b15f72a](https://github.com/oneulddu/Retrine/commit/b15f72a67c8f428805883772265666c2ae595739))

### Performance

* Cache blur rasterization for inactive karaoke lyric lines ([#190](https://github.com/oneulddu/Retrine/issues/190)) ([16125c3](https://github.com/oneulddu/Retrine/commit/16125c3d3003a7a9c776529fd1defe3c19aba4ad)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Stop capturing obscured home playback indicator and immersive lyrics background ([#190](https://github.com/oneulddu/Retrine/issues/190)) ([6eff0a8](https://github.com/oneulddu/Retrine/commit/6eff0a8c98dca14c1f1e117e557b1dd741f913bf)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)

## [1.0.2-beta.2](https://github.com/oneulddu/Retrine/compare/v1.0.2-beta.1...v1.0.2-beta.2) (2026-12-13)


### Fixes

* 검색 자동완성에 추천어만 남을 때 배경 색상 잔상 제거 ([b3e7650](https://github.com/oneulddu/Retrine/commit/b3e7650ffda9396e264d05ef535375de3932bc5c))
* 곡 컨텍스트 메뉴에 아티스트 옆 앨범 이름 표시 옵션 추가 ([#175](https://github.com/oneulddu/Retrine/issues/175)) ([3068d82](https://github.com/oneulddu/Retrine/commit/3068d82f5e7607902cea5a381b39a00f90c023d9)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 뒤로가기 버튼 전환 시 앨범·플레이리스트 화면 잔상 제거 ([#185](https://github.com/oneulddu/Retrine/issues/185)) ([695bd0a](https://github.com/oneulddu/Retrine/commit/695bd0a46ea73b23659f0db2de129db097332ca9)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 디스플레이 콜백 밖 가사 클록 기준 시각 보정 ([9f32811](https://github.com/oneulddu/Retrine/commit/9f32811ab1c4c714d3c13d1927bcd888888c885c))
* 라이브러리 헤더 정렬 및 긴 앨범 제목 스크롤 겹침 수정 ([#183](https://github.com/oneulddu/Retrine/issues/183)) ([ec13f75](https://github.com/oneulddu/Retrine/commit/ec13f75e65d188091a7d9afd586f842b3d67eed7)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 앨범 페이지 세로 커버·하단 배경 색상·프레이밍 수정 ([#187](https://github.com/oneulddu/Retrine/issues/187)) ([c27300d](https://github.com/oneulddu/Retrine/commit/c27300d1657906caff0ccea17afa4e43a7ab26f7)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 앨범·아티스트 히어로 페이드·프레이밍·하단 색상 수정 ([#186](https://github.com/oneulddu/Retrine/issues/186)) ([14a683f](https://github.com/oneulddu/Retrine/commit/14a683f97062f89b7bdb6ce5fb335757dfa44a91)), closes [#187](https://github.com/oneulddu/Retrine/issues/187) [#169](https://github.com/oneulddu/Retrine/issues/169)
* 앨범·재생목록 가사 일괄 번역 추가 ([#127](https://github.com/oneulddu/Retrine/issues/127)) ([52dcb40](https://github.com/oneulddu/Retrine/commit/52dcb4011bf43f5fdfdbdd8091cc42d6a35bae96)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 잠금화면 곡 넘김 및 전경 복귀 플레이어 회귀 수정 ([#187](https://github.com/oneulddu/Retrine/issues/187)) ([1a6eb6d](https://github.com/oneulddu/Retrine/commit/1a6eb6d14e3e0b68c12c7243f538aec604913935)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 재설계 앨범·재생목록 ⋯ 메뉴 커스텀 지원 ([#127](https://github.com/oneulddu/Retrine/issues/127)) ([d849fe3](https://github.com/oneulddu/Retrine/commit/d849fe3e5a2f7814b19e62aa97c5cc3db289cffb)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 재설계 팟캐스트 페이지 레이아웃·재생 버튼·탭 블러 수정 ([#189](https://github.com/oneulddu/Retrine/issues/189)) ([9c542a8](https://github.com/oneulddu/Retrine/commit/9c542a82fbde5a93ea7876aec5c701fd296647ad)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 포그라운드 셀룰러 가사 쿨다운·발열 게이트 및 복구 폭주 완화 ([#178](https://github.com/oneulddu/Retrine/issues/178)) ([5f23a71](https://github.com/oneulddu/Retrine/commit/5f23a71b375218dfddc26ee677c1ea672d419dc8)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 플레이어 메뉴 설정에서 개별 Spotify 옵션 배치 지원 ([#177](https://github.com/oneulddu/Retrine/issues/177)) ([8cd353a](https://github.com/oneulddu/Retrine/commit/8cd353a83a5f061490265f45bf09508cd38fbcc7)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 활성화 전 커버 안전 영역 무효화 및 재정렬 보정 ([#187](https://github.com/oneulddu/Retrine/issues/187)) ([de777c0](https://github.com/oneulddu/Retrine/commit/de777c0b203bcb223161eceaa112c2532f75b085))


### Performance

* 가사·모션·Live Activity·커버·AI 저장소 중복 조회 제거 ([0374158](https://github.com/oneulddu/Retrine/commit/0374158230bae9a43a78380e9d51beffbad8ac83))
* 백그라운드 가사·Rive 디스플레이 클럭 정지 보강 ([#188](https://github.com/oneulddu/Retrine/issues/188)) ([ef6dbfb](https://github.com/oneulddu/Retrine/commit/ef6dbfb931a7c5ea64cb61860092663b72c7d043)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 앨범·아티스트 아트워크 로딩 속도 개선 및 잔상 완화 ([#187](https://github.com/oneulddu/Retrine/issues/187)) ([2d7f24d](https://github.com/oneulddu/Retrine/commit/2d7f24d804c2f0bd2a945819e4928458ab8ed22a)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 재생 화면 배경 캡처·시간 숫자 재렌더링 절감 ([#188](https://github.com/oneulddu/Retrine/issues/188), [#190](https://github.com/oneulddu/Retrine/issues/190)) ([e17894c](https://github.com/oneulddu/Retrine/commit/e17894c26c25be31349e9bc9da99af8c8c057c77))

<!-- en -->
**English**

### Fixes

* Removed background color artifacts when only suggested terms remain in search autocomplete ([b3e7650](https://github.com/oneulddu/Retrine/commit/b3e7650ffda9396e264d05ef535375de3932bc5c))
* Added an option to display the album name next to the artist in the song context menu ([#175](https://github.com/oneulddu/Retrine/issues/175)) ([3068d82](https://github.com/oneulddu/Retrine/commit/3068d82f5e7607902cea5a381b39a00f90c023d9)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Removed screen ghosting on album and playlist screens during back button transitions. ([#185](https://github.com/oneulddu/Retrine/issues/185)) ([695bd0a](https://github.com/oneulddu/Retrine/commit/695bd0a46ea73b23659f0db2de129db097332ca9)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Adjusted the lyrics clock reference time outside the display callback ([9f32811](https://github.com/oneulddu/Retrine/commit/9f32811ab1c4c714d3c13d1927bcd888888c885c))
* Fixed library header alignment and scroll overlap for long album titles ([#183](https://github.com/oneulddu/Retrine/issues/183)) ([ec13f75](https://github.com/oneulddu/Retrine/commit/ec13f75e65d188091a7d9afd586f842b3d67eed7)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Fixed vertical cover, bottom background color, and framing on the album page ([#187](https://github.com/oneulddu/Retrine/issues/187)) ([c27300d](https://github.com/oneulddu/Retrine/commit/c27300d1657906caff0ccea17afa4e43a7ab26f7)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Adjusted album and artist hero fade, framing, and bottom color ([#186](https://github.com/oneulddu/Retrine/issues/186)) ([14a683f](https://github.com/oneulddu/Retrine/commit/14a683f97062f89b7bdb6ce5fb335757dfa44a91)), closes [#187](https://github.com/oneulddu/Retrine/issues/187) [#169](https://github.com/oneulddu/Retrine/issues/169)
* Added batch lyrics translation for albums and playlists ([#127](https://github.com/oneulddu/Retrine/issues/127)) ([52dcb40](https://github.com/oneulddu/Retrine/commit/52dcb4011bf43f5fdfdbdd8091cc42d6a35bae96)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Fixed player regressions when skipping tracks on the lock screen and returning to the foreground. ([#187](https://github.com/oneulddu/Retrine/issues/187)) ([1a6eb6d](https://github.com/oneulddu/Retrine/commit/1a6eb6d14e3e0b68c12c7243f538aec604913935)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Support for customizing redesigned album and playlist ⋯ menus ([#127](https://github.com/oneulddu/Retrine/issues/127)) ([d849fe3](https://github.com/oneulddu/Retrine/commit/d849fe3e5a2f7814b19e62aa97c5cc3db289cffb)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Redesigned podcast page layout; fixed play button and tab blur ([#189](https://github.com/oneulddu/Retrine/issues/189)) ([9c542a8](https://github.com/oneulddu/Retrine/commit/9c542a82fbde5a93ea7876aec5c701fd296647ad)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Foreground cellular lyrics cooldown, thermal gating, and recovery storm mitigation. ([#178](https://github.com/oneulddu/Retrine/issues/178)) ([5f23a71](https://github.com/oneulddu/Retrine/commit/5f23a71b375218dfddc26ee677c1ea672d419dc8)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Added support for placing individual Spotify options in player menu settings ([#177](https://github.com/oneulddu/Retrine/issues/177)) ([8cd353a](https://github.com/oneulddu/Retrine/commit/8cd353a83a5f061490265f45bf09508cd38fbcc7)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Corrected cover safe area invalidation and realignment before activation ([#187](https://github.com/oneulddu/Retrine/issues/187)) ([de777c0](https://github.com/oneulddu/Retrine/commit/de777c0b203bcb223161eceaa112c2532f75b085))

### Performance

* Removed duplicate queries for lyrics, motion, Live Activities, covers, and AI storage ([0374158](https://github.com/oneulddu/Retrine/commit/0374158230bae9a43a78380e9d51beffbad8ac83))
* Improved display clock stopping for background lyrics and Rive ([#188](https://github.com/oneulddu/Retrine/issues/188)) ([ef6dbfb](https://github.com/oneulddu/Retrine/commit/ef6dbfb931a7c5ea64cb61860092663b72c7d043)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Improved loading speed and reduced ghosting for album and artist artwork. ([#187](https://github.com/oneulddu/Retrine/issues/187)) ([2d7f24d](https://github.com/oneulddu/Retrine/commit/2d7f24d804c2f0bd2a945819e4928458ab8ed22a)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Reduced re-rendering of playback screen background capture and time digits ([#188](https://github.com/oneulddu/Retrine/issues/188), [#190](https://github.com/oneulddu/Retrine/issues/190)) ([e17894c](https://github.com/oneulddu/Retrine/commit/e17894c26c25be31349e9bc9da99af8c8c057c77))

## [1.0.2-beta.1](https://github.com/oneulddu/Retrine/compare/v1.0.1...v1.0.2-beta.1) (2026-12-12)


### Fixes

* AI DJ 옵저버 순서 경합 시 대기열 빈 화면 고착 방지 ([#149](https://github.com/oneulddu/Retrine/issues/149)) ([58d65b2](https://github.com/oneulddu/Retrine/commit/58d65b28f476a7d283cc6ab266333faebe2e6727))
* AI DJ 푸터 대기열 스타일 연동 및 재생 스냅샷 표시 ([#149](https://github.com/oneulddu/Retrine/issues/149)) ([259a1bb](https://github.com/oneulddu/Retrine/commit/259a1bb65cdcf4ae7c7c1e24ec56190c18b53bf2))
* AI DJ 형제 플레이어 대기열 전달 및 재생 스냅샷 추가 ([#149](https://github.com/oneulddu/Retrine/issues/149)) ([833e43c](https://github.com/oneulddu/Retrine/commit/833e43c5000de68b2ce5b3b926341d182940c715))
* DJ 멘트 아트워크 복구 및 DJ 설정 페이지 분리 ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([b32adc2](https://github.com/oneulddu/Retrine/commit/b32adc27eab13995948b312235fbdc3c874d0b5e))
* Pixie 레이아웃 가드 길이 검증 및 단위 테스트 추가 ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([ced4709](https://github.com/oneulddu/Retrine/commit/ced4709c8b94abc13d0184620fc5c56b555f041c))
* Pixie 자동 탐색·WireGuard 기록 검증 보강 ([#180](https://github.com/oneulddu/Retrine/issues/180)) ([abe2367](https://github.com/oneulddu/Retrine/commit/abe236787f17c9b237397d8572f629fec1484f74))
* Spotify 9.2.4·9.2.6 Pixie 다운로드 지원 ([b49c475](https://github.com/oneulddu/Retrine/commit/b49c4759311058e6dc6619d631beefb6d6b53ca7)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Spotify 9.2.4·9.2.6 호환성 및 플래그 추출기 보정 ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([ae2e55a](https://github.com/oneulddu/Retrine/commit/ae2e55a786ff36b7c5a4df25a7965c4bbfd2626c))
* WireGuard 키체인 지속성·활성화 실패 안내 개선 ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([ef546be](https://github.com/oneulddu/Retrine/commit/ef546be5d5ef20586270b3682d72c5db98481165))
* 레거시 글래스 시트·미니 플레이어 진행선·플레이리스트 칩 보정 ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([fded22b](https://github.com/oneulddu/Retrine/commit/fded22b73e2450b00ca3a3055d5d785063a55dea))
* 레거시 드롭다운 라이브 행 전환 및 라이브러리 생성 직접 열기 ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([39c8dc3](https://github.com/oneulddu/Retrine/commit/39c8dc314f8b730a84158b3f86cc2b77fbdbabd2))
* 배터리 소모 및 발열 원인 4개 경로 수정 ([#178](https://github.com/oneulddu/Retrine/issues/178)) ([5393e80](https://github.com/oneulddu/Retrine/commit/5393e80ee1016b5cb03ff2500ffffb687545d83f)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 새 Spotify 버전에서 Pixie·WireGuard 자동 지원 ([3a66070](https://github.com/oneulddu/Retrine/commit/3a66070f13235353826c38c905096838ff705b19))
* 아티스트 프로필 팔로우 버튼 터치 가로채기 수정 ([#176](https://github.com/oneulddu/Retrine/issues/176)) ([1d6a30c](https://github.com/oneulddu/Retrine/commit/1d6a30cb469c49938b91b11e635a93f9694c5e8f)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 아티스트·앨범 스크롤 튐과 발매작 숨김 스크롤바 갱신 수정 ([#174](https://github.com/oneulddu/Retrine/issues/174), [#172](https://github.com/oneulddu/Retrine/issues/172)) ([786db1a](https://github.com/oneulddu/Retrine/commit/786db1aaf9ee5d19b8c5edd9e06976bfa03a4345)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 알송 가사 오매칭 개선 및 설정 백업 누락 수정 ([#170](https://github.com/oneulddu/Retrine/issues/170)) ([e26e932](https://github.com/oneulddu/Retrine/commit/e26e9329c8f7682971fd6c2c5c77cd87bcdb1189))
* 영상 전환 중 플레이어 종료 방지 ([#149](https://github.com/oneulddu/Retrine/issues/149)) ([b7ecd82](https://github.com/oneulddu/Retrine/commit/b7ecd82fe89e18de63a370fa8eb0bca61dffc55d))
* 오프라인에서 내장 WireGuard 엔진 일시 중지 및 자동 재개 ([b03b239](https://github.com/oneulddu/Retrine/commit/b03b23998420b20fd21dbd8cc8d2e257a39fe6af))
* 요금제 라벨 배지 배경·텍스트 색상 분리 적용 ([#173](https://github.com/oneulddu/Retrine/issues/173)) ([333e80b](https://github.com/oneulddu/Retrine/commit/333e80b60971fc4e62c6b663ca2968be8a6af5f6)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 잠금 화면 모션 가사 프리페치 우선순위 역전 및 유휴 복구 수정 ([#171](https://github.com/oneulddu/Retrine/issues/171)) ([525b870](https://github.com/oneulddu/Retrine/commit/525b87090545b12c093016ed130994ef43f94d10)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 잠금화면 전환 잔상·가사 복귀 커버·앨범 배지 위치 수정 ([#179](https://github.com/oneulddu/Retrine/issues/179)) ([c5a3aa9](https://github.com/oneulddu/Retrine/commit/c5a3aa936065d3906bee61204a0867572612d732)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 재생 모드 전환 시 커버와 컨트롤 위치 유지 ([#149](https://github.com/oneulddu/Retrine/issues/149)) ([43602c1](https://github.com/oneulddu/Retrine/commit/43602c170e03ad744c29c3d872407612bd2521d6))
* 콜드 런치 전경 준비 조기 실행 및 하네스 선언 위치 수정 ([#179](https://github.com/oneulddu/Retrine/issues/179)) ([9a3efd4](https://github.com/oneulddu/Retrine/commit/9a3efd4c1a4f65d829fc851f4767090e747c04b4))


### Performance

* 뷰 탐색·클래스 캐시·핫 훅 경량화 선별 이식 ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([2f98a12](https://github.com/oneulddu/Retrine/commit/2f98a124a416b9760ce32aa8b30d91eff9583913))
* 유체 배경 GPU 잉크 샘플링 전환 및 블러 탭 폴딩 ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([9234614](https://github.com/oneulddu/Retrine/commit/9234614064f425b9085bd56515fdbb040a41340d)), closes [#150](https://github.com/oneulddu/Retrine/issues/150)
* 유휴 재생 오디오 프로브·버퍼 훅 부하 절감 ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([9776c0f](https://github.com/oneulddu/Retrine/commit/9776c0ffc0fb2fca5104de4388f428a1bbff7d5d)), closes [#150](https://github.com/oneulddu/Retrine/issues/150)
* 패키징 단일 패스 통합 및 빌드·검증 파이프라인 최적화 ([#150](https://github.com/oneulddu/Retrine/issues/150)) ([77d3108](https://github.com/oneulddu/Retrine/commit/77d31080c0319005d9226ef6723bf308cc1a2e9d)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* 훅·타이머·Live Activity 유휴 작업 선별 제거 ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([5173607](https://github.com/oneulddu/Retrine/commit/5173607629e517df13c28fb5e98c593917564eed))

<!-- en -->
**English**

### Fixes

* Prevented the AI DJ queue from getting stuck on a blank screen during observer race conditions. ([#149](https://github.com/oneulddu/Retrine/issues/149)) ([58d65b2](https://github.com/oneulddu/Retrine/commit/58d65b28f476a7d283cc6ab266333faebe2e6727))
* Applied AI DJ queue styles to the footer and displayed playback snapshots. ([#149](https://github.com/oneulddu/Retrine/issues/149)) ([259a1bb](https://github.com/oneulddu/Retrine/commit/259a1bb65cdcf4ae7c7c1e24ec56190c18b53bf2))
* Passed AI DJ queue to sibling players and added playback snapshots. ([#149](https://github.com/oneulddu/Retrine/issues/149)) ([833e43c](https://github.com/oneulddu/Retrine/commit/833e43c5000de68b2ce5b3b926341d182940c715))
* Restored DJ commentary artwork and separated DJ settings page ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([b32adc2](https://github.com/oneulddu/Retrine/commit/b32adc27eab13995948b312235fbdc3c874d0b5e))
* Added Pixie layout guard length validation and unit tests ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([ced4709](https://github.com/oneulddu/Retrine/commit/ced4709c8b94abc13d0184620fc5c56b555f041c))
* Enhanced Pixie auto-discovery and WireGuard record verification ([#180](https://github.com/oneulddu/Retrine/issues/180)) ([abe2367](https://github.com/oneulddu/Retrine/commit/abe236787f17c9b237397d8572f629fec1484f74))
* Support Pixie download for Spotify 9.2.4 and 9.2.6 ([b49c475](https://github.com/oneulddu/Retrine/commit/b49c4759311058e6dc6619d631beefb6d6b53ca7)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Spotify 9.2.4 and 9.2.6 compatibility and flag extractor adjustments ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([ae2e55a](https://github.com/oneulddu/Retrine/commit/ae2e55a786ff36b7c5a4df25a7965c4bbfd2626c))
* Improved WireGuard keychain persistence and activation failure guidance ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([ef546be](https://github.com/oneulddu/Retrine/commit/ef546be5d5ef20586270b3682d72c5db98481165))
* Adjusted legacy glass sheet, mini player progress line, and playlist chips ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([fded22b](https://github.com/oneulddu/Retrine/commit/fded22b73e2450b00ca3a3055d5d785063a55dea))
* Legacy dropdown live row transitions and direct opening of library creation ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([39c8dc3](https://github.com/oneulddu/Retrine/commit/39c8dc314f8b730a84158b3f86cc2b77fbdbabd2))
* Fixed 4 paths causing battery drain and overheating ([#178](https://github.com/oneulddu/Retrine/issues/178)) ([5393e80](https://github.com/oneulddu/Retrine/commit/5393e80ee1016b5cb03ff2500ffffb687545d83f)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Automatic Pixie·WireGuard support in new Spotify versions ([3a66070](https://github.com/oneulddu/Retrine/commit/3a66070f13235353826c38c905096838ff705b19))
* Fixed touch interception on the artist profile Follow button. ([#176](https://github.com/oneulddu/Retrine/issues/176)) ([1d6a30c](https://github.com/oneulddu/Retrine/commit/1d6a30cb469c49938b91b11e635a93f9694c5e8f)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Fixed artist/album scroll jumping and scrollbar updates when hiding releases ([#174](https://github.com/oneulddu/Retrine/issues/174), [#172](https://github.com/oneulddu/Retrine/issues/172)) ([786db1a](https://github.com/oneulddu/Retrine/commit/786db1aaf9ee5d19b8c5edd9e06976bfa03a4345)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Improved Alsong lyrics matching and fixed missing settings backup ([#170](https://github.com/oneulddu/Retrine/issues/170)) ([e26e932](https://github.com/oneulddu/Retrine/commit/e26e9329c8f7682971fd6c2c5c77cd87bcdb1189))
* Prevent player from closing during video transitions ([#149](https://github.com/oneulddu/Retrine/issues/149)) ([b7ecd82](https://github.com/oneulddu/Retrine/commit/b7ecd82fe89e18de63a370fa8eb0bca61dffc55d))
* Pause and automatically resume the built-in WireGuard engine when offline ([b03b239](https://github.com/oneulddu/Retrine/commit/b03b23998420b20fd21dbd8cc8d2e257a39fe6af))
* Separated background and text colors for pricing plan label badges. ([#173](https://github.com/oneulddu/Retrine/issues/173)) ([333e80b](https://github.com/oneulddu/Retrine/commit/333e80b60971fc4e62c6b663ca2968be8a6af5f6)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Fixed lock screen motion lyrics prefetch priority inversion and idle recovery ([#171](https://github.com/oneulddu/Retrine/issues/171)) ([525b870](https://github.com/oneulddu/Retrine/commit/525b87090545b12c093016ed130994ef43f94d10)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Fixed lock screen transition afterimages, album cover display when returning from lyrics, and album badge positioning. ([#179](https://github.com/oneulddu/Retrine/issues/179)) ([c5a3aa9](https://github.com/oneulddu/Retrine/commit/c5a3aa936065d3906bee61204a0867572612d732)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Maintain cover and control positions when switching playback modes ([#149](https://github.com/oneulddu/Retrine/issues/149)) ([43602c1](https://github.com/oneulddu/Retrine/commit/43602c170e03ad744c29c3d872407612bd2521d6))
* Run cold launch foreground preparation earlier and adjust harness declaration location ([#179](https://github.com/oneulddu/Retrine/issues/179)) ([9a3efd4](https://github.com/oneulddu/Retrine/commit/9a3efd4c1a4f65d829fc851f4767090e747c04b4))

### Performance

* Selectively ported optimizations for view traversal, class cache, and hot hooks ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([2f98a12](https://github.com/oneulddu/Retrine/commit/2f98a124a416b9760ce32aa8b30d91eff9583913))
* Switched fluid background to GPU ink sampling and folded blur taps ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([9234614](https://github.com/oneulddu/Retrine/commit/9234614064f425b9085bd56515fdbb040a41340d)), closes [#150](https://github.com/oneulddu/Retrine/issues/150)
* Reduced audio probe and buffer hook overhead during idle playback ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([9776c0f](https://github.com/oneulddu/Retrine/commit/9776c0ffc0fb2fca5104de4388f428a1bbff7d5d)), closes [#150](https://github.com/oneulddu/Retrine/issues/150)
* Consolidated packaging into a single pass and optimized the build and verification pipeline. ([#150](https://github.com/oneulddu/Retrine/issues/150)) ([77d3108](https://github.com/oneulddu/Retrine/commit/77d31080c0319005d9226ef6723bf308cc1a2e9d)), closes [#169](https://github.com/oneulddu/Retrine/issues/169)
* Selectively removed idle tasks for hooks, timers, and Live Activity ([#169](https://github.com/oneulddu/Retrine/issues/169)) ([5173607](https://github.com/oneulddu/Retrine/commit/5173607629e517df13c28fb5e98c593917564eed))

## [1.0.1](https://github.com/oneulddu/Retrine/compare/v1.0.0...v1.0.1) (2026-12-11)


### Features

* Apple Music 스타일의 재설계 플레이어, Fluid 배경, 가사 및 재생목록 구성과 배경·비주얼라이저 통합 시트, 회전 CD 커버, Nebula 강도 조절 추가
* iOS 26 미만 기기용 Legacy Liquid Glass 지원(탭바 2.0, 미니플레이어 모프 전환, 컨트롤·시트·알림·드롭다운 메뉴) 추가
* 탭 바 통합 편집(배치·숨김·이름·아이콘), 플레이어 메뉴 구성 편집, 저장 버튼 모양(별·체크·하트), 유리 재질·색조·터치 반응, 유해 콘텐츠 배지 스타일, 미니 플레이어 아티스트 표시 옵션 추가
* 아티스트 커스텀 로고 및 비파괴 로고 편집기, 앨범 커버 길게 눌러 움직이는 커버 고르기, 목록·재생 바 로컬 움직이는 커버 및 재생 중 막대 표시 추가
* 아티스트 프로필 개별 릴리스 숨기기, 아티스트 재생 버튼 길게 눌러 셔플, 앨범 트랙 번호 디스크별 표시, 플레이리스트 헤더 정보 표시 스위치 추가
* 계정 설정 요금제 라벨 커스텀·숨김 옵션, 스모크 유리 등 추가 앱 아이콘 변형, Safari에서 Spotify 링크를 Retrine으로 여는 확장 추가
* 알송 가사 제공자 및 수동 검색, 재설계 가사 줄별 개인 편집·저장, 백킹 보컬 타이밍 표시, 가사 버튼 길게 눌러 가사 소스·싱크 열기 추가
* 모든 곡 가사 가져오기, 로컬 파일 내장 가사, Pixie 다운로드 곡 오프라인 가사 저장 및 오프라인 가사 열기, 잠금 화면 가사 글꼴 크기 선택 추가
* AI DJ 대기열·Let DJ Pick, 일시정지 중 곡을 넘겨도 일시정지 유지, 출력별 좌우 밸런스 및 오디오 프리셋 백업 포함 추가
* 플레이어와 Connect 시트에 연결된 Apple 기기 제품 그림 및 CarPlay 출력 아이콘 표시 추가
* 설정 첫 화면 6구역 개편, 아래로 당겨 설정 검색, 업데이트 화면 앱 소스 추가(RyukSign 포함) 및 한국어 외 환경 영어 체인지로그 표시 지원
* Spotify 9.2.2·9.2.4 호환 지원(Spotify 9.1.78·9.1.88 지원 종료)

### Performance

* 화면 꺼짐·백그라운드·비활성 중 가사 시계·조회, 오디오 경로, 네트워크, 플레이어 UI, 방향 센서 및 유휴 작업 대폭 절감
* Smooth·Fluid 배경, 아티스트 블러, 애니메이션 커버, 가사 렌더링, Sing 모델, 무손실 엔진 및 컨볼버의 CPU·GPU·메모리 사용량 최적화
* 설정 진입 시 메인 스레드 멈춤 제거, 설정·다국어·유리·훅·저장소·파서·Live Activity 핫패스 캐싱 및 WireGuard 비활성 시 런타임 지연 로드

### Fixes

* AI DJ·뮤직비디오·팟캐스트·일반 재생 전반의 재설계 플레이어 레이아웃 통일 및 모드 전환 시 버튼·커버·대기열 상태 복구 개선
* 앨범·아티스트 커버 비율에 맞춘 헤더 공간 확보, 앨범 트랙 번호 및 이모지 제목 열 정렬, 작은 보관함 필터 바 초기 접기, 팟캐스트 챕터 제목 정렬 수정
* 전체 화면·잠금 화면·믹스 전환 시 아트워크 및 애니메이션 커버 일관성, 미니 플레이어 인라인 배지 빈 공간, 재설계 노래방 아이콘·제스처·전환 애니메이션 개선
* 대기열 드래그·재정렬·최근 재생 이력 보존, 1.2배속 초과 재생 끊김, 오디오 렌더링 안정성, Connect·AirPods·CarPlay 출력 표시 및 음량 바 수정
* iOS 16·18 호환성, 글꼴·설정 가져오기, RTL 및 큰 글자 크기 레이아웃, QQ·NetEase·중국어 가사 매칭, 보안·개인정보 보호 보강

<!-- en -->
**English**

### Features

* Redesigned player, Fluid background, lyrics, and playlist layouts inspired by Apple Music, plus a unified background and visualizer sheet, spinning CD cover style, and Nebula intensity control
* Legacy Liquid Glass support for iOS versions below 26, including Tab Bar 2.0, mini-player morph transitions, controls, sheets, alerts, and dropdown menus
* Expanded customization including unified tab bar editing, player menu editor, save button styles (star, checkmark, heart), glass material, tint, touch feedback, explicit badge styles, and mini-player artist display
* Custom artist logos with a non-destructive editor, long-press album covers to pick animated artwork, local animated covers in lists and the playback bar, and live playing indicator bars
* Hide individual releases on artist profiles, long-press artist Play to shuffle, show album track numbers by disc, and toggle playlist header details
* Custom and hidden plan label options in Account Settings, additional alternate app icons including smoke glass, and a Safari extension to open Spotify links in Retrine
* ALSong lyrics provider and manual search, per-line personal lyric editing in Redesign, backing vocals timing display, and long-press the lyrics button for sources and sync
* Fetch lyrics for all tracks, embedded local file lyrics, offline lyrics saving and access for Pixie downloads, and lock screen lyrics font size options
* AI DJ queue and Let DJ Pick support, keep paused when skipping tracks, per-output stereo balance, and audio presets included in settings backup
* Product artwork for connected Apple devices and CarPlay icons in the player footer and Connect sheet
* Reorganized Settings home into six categories, pull down to search settings, app source links on the Updates screen including RyukSign, and English changelogs for non-Korean locales
* Compatibility with Spotify 9.2.2 and 9.2.4 (dropped support for Spotify 9.1.78 and 9.1.88)

### Performance

* Significantly reduced idle CPU, network, audio, sensor, lyric lookup, and player UI work in the background and while the screen is off
* Reduced CPU, GPU, and memory usage across Smooth and Fluid backgrounds, artist blur, animated covers, lyric rendering, Sing models, lossless playback, and convolver buffers
* Eliminated main-thread hangs when opening Settings, cached hot paths across preferences, localization, glass, hooks, storage, parsers, and Live Activities, and deferred WireGuard runtime loading until enabled

### Fixes

* Unified redesigned player layouts across normal playback, AI DJ, music videos, and podcasts, with reliable button, cover, and queue restoration when switching modes
* Adjusted album and artist header spacing for cover aspect ratios, aligned album track numbers and emoji titles, restored compact library filter collapse, and aligned podcast chapter titles
* Improved artwork and animated cover consistency across fullscreen, lock screen, and mix transitions, removed mini-player inline badge gaps, and refined karaoke icons, gestures, and transitions
* Fixed queue dragging, reordering, and recently played history, playback above 1.2x speed, audio render stability, and Connect, AirPods, and CarPlay icon and volume bar behavior
* Fixed iOS 16 and 18 compatibility, font and settings import, RTL and large text layouts, QQ, NetEase, and Chinese lyric matching, and security and privacy hardening

## [1.0.1-beta.16](https://github.com/oneulddu/Retrine/compare/v1.0.1-beta.15...v1.0.1-beta.16) (2026-12-11)


### Fixes

* Redesign 가사를 줄별로 고쳐 저장 ([#164](https://github.com/oneulddu/Retrine/issues/164)) ([b19e055](https://github.com/oneulddu/Retrine/commit/b19e0553f3bc28701e8c2a10d11b96a2bb7c1939))
* 계정 설정 요금제 라벨 커스텀·숨김 옵션 추가 ([#162](https://github.com/oneulddu/Retrine/issues/162)) ([4d7c48f](https://github.com/oneulddu/Retrine/commit/4d7c48fab7000fde1af7b419838c58b39995dca1))
* 백그라운드에서 모든 트랙 가사 훅 유휴 작업 중단 ([#157](https://github.com/oneulddu/Retrine/issues/157)) ([5c42d26](https://github.com/oneulddu/Retrine/commit/5c42d265920486bb1f1e81e6fb46cef69d369ed6))
* 아티스트 사진과 이름 사이 공간 확보 ([#165](https://github.com/oneulddu/Retrine/issues/165)) ([460dc20](https://github.com/oneulddu/Retrine/commit/460dc20cea5dc65a32c5a1fde34f6e9340284d21))
* 아티스트 프로필에서 개별 릴리스 숨기기 지원 ([#163](https://github.com/oneulddu/Retrine/issues/163)) ([8c0f5dd](https://github.com/oneulddu/Retrine/commit/8c0f5ddc0735b1ef7feb99be7618305f553e188d))
* 알송 가사 제공자 및 수동 검색 추가 ([#152](https://github.com/oneulddu/Retrine/issues/152)) ([d282d77](https://github.com/oneulddu/Retrine/commit/d282d7706e4069827c2018a9d77057b55a3f12be))
* 앨범 커버 비율에 맞춰 헤더 공간 확보 ([#165](https://github.com/oneulddu/Retrine/issues/165)) ([e0c7e25](https://github.com/oneulddu/Retrine/commit/e0c7e259e883979c0f8b82eeb79515b2f1447569))
* 앨범 트랙 번호를 고정 열에 가운데 정렬 ([#154](https://github.com/oneulddu/Retrine/issues/154)) ([66b76e1](https://github.com/oneulddu/Retrine/commit/66b76e185aca619837a7ee61712d19d6b0d9fdb1))
* 이모지 제목과 현재 곡 줄도 같은 열에 맞춤 ([#154](https://github.com/oneulddu/Retrine/issues/154)) ([8dd74d2](https://github.com/oneulddu/Retrine/commit/8dd74d2aa62343f0f3c3d947901313d43c8d7a26))
* 작은 보관함 필터 바 초기 접기 누락 및 헤더 순서 수정 ([#161](https://github.com/oneulddu/Retrine/issues/161)) ([971e08e](https://github.com/oneulddu/Retrine/commit/971e08e6620d0623eb53883c3a1ecf055da4a64a))
* 잠금화면 곡 넘김 커버·플루이드 배경·배지 정리 ([#154](https://github.com/oneulddu/Retrine/issues/154)) ([3b89a38](https://github.com/oneulddu/Retrine/commit/3b89a38898381a8cbc9815a3998f62fb20a6f471))
* 재생 바를 끌 때 굵어진 막대 윗모서리가 깎이지 않도록 ([#154](https://github.com/oneulddu/Retrine/issues/154)) ([9167486](https://github.com/oneulddu/Retrine/commit/91674860d396f3f0c07bd2c948bbda4c44c8ad98))
* 재설계 노래방 아이콘·제스처·전환 애니메이션 개선 ([#158](https://github.com/oneulddu/Retrine/issues/158)) ([b28d0d0](https://github.com/oneulddu/Retrine/commit/b28d0d07e0c14b35f18a8b5a599d910d0f5413e6))
* 재설계 미니 플레이어 아티스트 앞 인라인 배지 빈 공간 제거 ([#159](https://github.com/oneulddu/Retrine/issues/159)) ([46064ff](https://github.com/oneulddu/Retrine/commit/46064ffbf28aae6bbd3dc6b355a4ad9276199d64))
* 전체 화면 커버·잠금 화면 애니메이션 아트워크 일관성 보강 ([#160](https://github.com/oneulddu/Retrine/issues/160)) ([42354f8](https://github.com/oneulddu/Retrine/commit/42354f8c3fa208a85273eaca9ee16b657a15e3a3))
* 정지된 미리보기 움직이는 커버 디코더 즉시 해제 ([555e2f8](https://github.com/oneulddu/Retrine/commit/555e2f864ee56e17b355bc633c4a8f529c3c4913))
* 팟캐스트 재생 시간 사이 챕터 제목 세로 높이 맞춤 ([#156](https://github.com/oneulddu/Retrine/issues/156)) ([8b5c5bf](https://github.com/oneulddu/Retrine/commit/8b5c5bf019776ce2caeff2680641804ba345e4c0))

<!-- en -->
**English**

### Fixes

* Redesign: Edit and save lyrics line by line ([#164](https://github.com/oneulddu/Retrine/issues/164)) ([b19e055](https://github.com/oneulddu/Retrine/commit/b19e0553f3bc28701e8c2a10d11b96a2bb7c1939))
* Added options to customize and hide plan labels in Account Settings ([#162](https://github.com/oneulddu/Retrine/issues/162)) ([4d7c48f](https://github.com/oneulddu/Retrine/commit/4d7c48fab7000fde1af7b419838c58b39995dca1))
* Stop all track lyrics hook idle tasks in the background ([#157](https://github.com/oneulddu/Retrine/issues/157)) ([5c42d26](https://github.com/oneulddu/Retrine/commit/5c42d265920486bb1f1e81e6fb46cef69d369ed6))
* Added space between artist photo and name ([#165](https://github.com/oneulddu/Retrine/issues/165)) ([460dc20](https://github.com/oneulddu/Retrine/commit/460dc20cea5dc65a32c5a1fde34f6e9340284d21))
* Support hiding individual releases on artist profiles ([#163](https://github.com/oneulddu/Retrine/issues/163)) ([8c0f5dd](https://github.com/oneulddu/Retrine/commit/8c0f5ddc0735b1ef7feb99be7618305f553e188d))
* Added ALSong lyrics provider and manual search ([#152](https://github.com/oneulddu/Retrine/issues/152)) ([d282d77](https://github.com/oneulddu/Retrine/commit/d282d7706e4069827c2018a9d77057b55a3f12be))
* Adjusted header space to match album cover aspect ratio ([#165](https://github.com/oneulddu/Retrine/issues/165)) ([e0c7e25](https://github.com/oneulddu/Retrine/commit/e0c7e259e883979c0f8b82eeb79515b2f1447569))
* Center album track numbers in a fixed column ([#154](https://github.com/oneulddu/Retrine/issues/154)) ([66b76e1](https://github.com/oneulddu/Retrine/commit/66b76e185aca619837a7ee61712d19d6b0d9fdb1))
* Align emoji titles and current track row to the same column ([#154](https://github.com/oneulddu/Retrine/issues/154)) ([8dd74d2](https://github.com/oneulddu/Retrine/commit/8dd74d2aa62343f0f3c3d947901313d43c8d7a26))
* Fixed missing initial collapse of the small storage filter bar and corrected header order ([#161](https://github.com/oneulddu/Retrine/issues/161)) ([971e08e](https://github.com/oneulddu/Retrine/commit/971e08e6620d0623eb53883c3a1ecf055da4a64a))
* Clean up lock screen track-skip cover, fluid background, and badges ([#154](https://github.com/oneulddu/Retrine/issues/154)) ([3b89a38](https://github.com/oneulddu/Retrine/commit/3b89a38898381a8cbc9815a3998f62fb20a6f471))
* Prevent top corners of the expanded playback bar from clipping when dragging ([#154](https://github.com/oneulddu/Retrine/issues/154)) ([9167486](https://github.com/oneulddu/Retrine/commit/91674860d396f3f0c07bd2c948bbda4c44c8ad98))
* Redesigned karaoke icon; improved gestures and transition animations. ([#158](https://github.com/oneulddu/Retrine/issues/158)) ([b28d0d0](https://github.com/oneulddu/Retrine/commit/b28d0d07e0c14b35f18a8b5a599d910d0f5413e6))
* Removed empty space before the inline badge in front of the artist in the redesigned mini-player ([#159](https://github.com/oneulddu/Retrine/issues/159)) ([46064ff](https://github.com/oneulddu/Retrine/commit/46064ffbf28aae6bbd3dc6b355a4ad9276199d64))
* Improved animated artwork consistency across the full-screen cover and lock screen. ([#160](https://github.com/oneulddu/Retrine/issues/160)) ([42354f8](https://github.com/oneulddu/Retrine/commit/42354f8c3fa208a85273eaca9ee16b657a15e3a3))
* Immediately release animated cover decoder on paused previews ([555e2f8](https://github.com/oneulddu/Retrine/commit/555e2f864ee56e17b355bc633c4a8f529c3c4913))
* Adjusted the vertical height of chapter titles between podcast playback times ([#156](https://github.com/oneulddu/Retrine/issues/156)) ([8b5c5bf](https://github.com/oneulddu/Retrine/commit/8b5c5bf019776ce2caeff2680641804ba345e4c0))

## [1.0.1-beta.15](https://github.com/oneulddu/Retrine/compare/v1.0.1-beta.14...v1.0.1-beta.15) (2026-12-10)


### Fixes

* [#151](https://github.com/oneulddu/Retrine/issues/151) 변경을 따라 CI 하네스 5건 복구 ([f59c9fc](https://github.com/oneulddu/Retrine/commit/f59c9fcd92b533d5c8c01ff8b4e7e1bcee05edb8))
* 1.2배속 초과 재생 시 믹서 토큰 버킷 제한이 끊김을 유발하지 않도록 보정 ([cfe62ee](https://github.com/oneulddu/Retrine/commit/cfe62ee9e53f67472a8250a236b10d6642032907))
* AI DJ 플레이어 열 때 레이아웃 무한 반복 해소 ([8e399fc](https://github.com/oneulddu/Retrine/commit/8e399fc924c5a344eab7464fcca3326044410a88))
* extract-flags 임시 바이너리 디렉터리 누수 제거 ([3053c90](https://github.com/oneulddu/Retrine/commit/3053c9048185364a3f3c3bcb2f64205664402e87))
* field-check.sh의 모든 바이너리를 .app 번들로 통일 ([04cc237](https://github.com/oneulddu/Retrine/commit/04cc23760ea6ef2df36d1d8e904d75af814210ba))
* floating-pills-check.sh의 삼중 따옴표 제거로 하네스 계획 감사 복구 ([4b78388](https://github.com/oneulddu/Retrine/commit/4b78388162a5dc4135b3049a6a84724e9c4fc554))
* iOS 18 네비게이션 바 클래스·뒤로가기 및 아티스트 좋아요 클리핑 수정 ([#142](https://github.com/oneulddu/Retrine/issues/142)) ([8d04ba4](https://github.com/oneulddu/Retrine/commit/8d04ba41572cf29b0c736fd59ab52794521b28bb))
* Live Activity 반복 전환에 Spotify 통합 옵션 요청을 사용 ([e214674](https://github.com/oneulddu/Retrine/commit/e21467414045ae577c0dd8b3b166e3a821b6b056))
* Live Activity 유휴 보고 재틱 방지 및 대기열 표시 메타데이터 비교 보완 ([5ec9ef8](https://github.com/oneulddu/Retrine/commit/5ec9ef80fd6b7dbf9f355dfe817e822452ff14c8))
* Live Activity가 변경 없는 플레이어 보고에 재실행되지 않도록 필터링 ([011538b](https://github.com/oneulddu/Retrine/commit/011538b6237c061fd4c686e0990bfa040be7346c))
* lyric preview margin 하네스의 가림 상태 선언 추출 ([c39f295](https://github.com/oneulddu/Retrine/commit/c39f2953f3cec4439ef5842dd3b683d0b1faf75c))
* Pixie 다운로드 곡의 오프라인 가사 저장을 추가 ([bed5796](https://github.com/oneulddu/Retrine/commit/bed5796142255907034c66e3cbcc53a21a4877bb))
* Pixie 오프라인 가사 삭제 검증에서 컬렉션 단위 중단을 제거 ([62be844](https://github.com/oneulddu/Retrine/commit/62be8448fa42f84c1228d90639a7323ce8a1001e))
* Pixie 오프라인 가사 삭제 세대를 요청 시점 기준으로 고정 ([b8a7630](https://github.com/oneulddu/Retrine/commit/b8a76309542237ae08758e9c6c546628a570ba1c))
* Pixie 오프라인 가사의 삭제 검증·세대 무효화·잠금 재개를 보강 ([ef2e651](https://github.com/oneulddu/Retrine/commit/ef2e6515d747c0ac718f5eca4171e669e049b41c))
* 가로 가사 종료 시 컨트롤러를 해제하고 다운로드 회전 주사율을 제한 ([ca0d452](https://github.com/oneulddu/Retrine/commit/ca0d4524cd3c4f8de8f1c4c7176e08264862b42d))
* 가로·와이드 가사 오프라인 전환과 커버 공간 보완 ([f2f9609](https://github.com/oneulddu/Retrine/commit/f2f96091c2d40db94bead2b87c4bf29d896205d8))
* 가사 50ms 흔들림·마퀴 위상·App Group 실패 처리 정리 ([#151](https://github.com/oneulddu/Retrine/issues/151)) ([d6ca572](https://github.com/oneulddu/Retrine/commit/d6ca572d7d2185f86d5f59fdecf2b30ade7f1659))
* 가사 한 줄이 꺼지면 커버를 제 크기로 표시 ([22e1844](https://github.com/oneulddu/Retrine/commit/22e1844082fb6204383503b1d40eb4f3d15252f1))
* 가사 화면의 임시 가림이 커버 자리 판단을 바꾸지 않도록 ([f97748c](https://github.com/oneulddu/Retrine/commit/f97748c9b998491ff3cfe33cf73cfb6352606f7e))
* 가사를 닫을 때 커버가 제 크기로 돌아오도록 ([f03f361](https://github.com/oneulddu/Retrine/commit/f03f361a1a085e1e4508b0cf57243ca9f9ef0afe))
* 검색 추천어가 보일 때도 상위 결과 색상 적용 ([#153](https://github.com/oneulddu/Retrine/issues/153)) ([1da0dcb](https://github.com/oneulddu/Retrine/commit/1da0dcb89af151ea9423584c8b5dbed43e9fc763))
* 꺼진 오디오 경로·중복 출력 감시·무손실 무음 진입 정리 ([#151](https://github.com/oneulddu/Retrine/issues/151)) ([7cadf89](https://github.com/oneulddu/Retrine/commit/7cadf89fae687911c482660ec9a35fac47c110a3))
* 모드 전환·가사 열림 중 가림 상태 및 플로팅 페이드 동기화 보강 ([4b8daaf](https://github.com/oneulddu/Retrine/commit/4b8daaf5f36fc238d24f6bdbbdc98c975b304f70))
* 백그라운드 가사 단어 싱크 재조회 및 설정 미리보기 활성 차단 ([#147](https://github.com/oneulddu/Retrine/issues/147)) ([cb3cac0](https://github.com/oneulddu/Retrine/commit/cb3cac0076b542b17f094bf57d14e2b01620c07f))
* 백그라운드 가사 조회·단절 재시도·취소·429 격리 정리 ([#151](https://github.com/oneulddu/Retrine/issues/151)) ([cc9f49e](https://github.com/oneulddu/Retrine/commit/cc9f49e0938525f0025e7d3b38b944b1435b601b))
* 백그라운드 오디오·네트워크·플레이어 UI 비활성 작업 절감 ([#146](https://github.com/oneulddu/Retrine/issues/146)) ([6bc1150](https://github.com/oneulddu/Retrine/commit/6bc1150bbb6dc266c44386d9014cea92b32a4e98))
* 비활성 중 Spotify 가사 시계·가사 레이아웃 정지 ([#151](https://github.com/oneulddu/Retrine/issues/151)) ([f7432bc](https://github.com/oneulddu/Retrine/commit/f7432bcb58d40b814f13fa5547778b410ea730d3))
* 시뮬레이터 테스트 음소거용 driver gain 명령을 추가 ([24bdf0a](https://github.com/oneulddu/Retrine/commit/24bdf0a9b9f6ccaec5e7b915b1501082ad2ec9a1))
* 아트워크·애니메이션 커버 조회·매칭·복구 안정성 개선 ([94f93b8](https://github.com/oneulddu/Retrine/commit/94f93b87052b599aa493a035862302a03c564f0d))
* 오프라인 가사 열린 상태에서 곡 전환 시 썸네일·배경색 갱신 ([e5738de](https://github.com/oneulddu/Retrine/commit/e5738de4ef82b857fa6358338f0675a0a8558a8f))
* 오프라인에서도 가사 버튼이 가사를 열도록 ([5424fe3](https://github.com/oneulddu/Retrine/commit/5424fe390889e2c61ede85e167efde480dbd761f))
* 잠금 중 DJ 세트 전환 완료 시 숨겨진 대기열 버튼 재그리기를 보류 ([93496d8](https://github.com/oneulddu/Retrine/commit/93496d84a957e1ebcbe31cace417bbb21d5fe863))
* 재설계 플레이어 AI DJ·뮤직비디오·팟캐스트 레이아웃 통일 ([#149](https://github.com/oneulddu/Retrine/issues/149)) ([398c0aa](https://github.com/oneulddu/Retrine/commit/398c0aa4e378cbb098549c2a947fc24e0fca91ec))
* 재설계 플레이어 오디오·뮤직비디오 전환 시 버튼·아이콘 복구 ([458a054](https://github.com/oneulddu/Retrine/commit/458a0544021acc51c71de53b0019e0062af9f82e))
* 커버 자리 예약 재진입과 CI 하네스 스텁 복구 ([4b4d8e0](https://github.com/oneulddu/Retrine/commit/4b4d8e050d2202d628be289454e6df0387a86c94))
* 화면 꺼짐 중 백그라운드 작업 줄이기 ([#151](https://github.com/oneulddu/Retrine/issues/151)) ([2ed8d66](https://github.com/oneulddu/Retrine/commit/2ed8d6630077531221180f49f092f7629a3da26e))


### Performance

* OfflineCompanion dyld 이미지 탐색 세대 캐싱 ([e62a4c9](https://github.com/oneulddu/Retrine/commit/e62a4c90bea4415399928c58160943ba1971a494))
* SGPrefs·SGLocalize·SGGlass 핫패스 조회 캐싱 ([379eddc](https://github.com/oneulddu/Retrine/commit/379eddcf5bc1319a1c0cf58a6543fc8407b63895))
* SGRebind 이미지별 Mach-O 배치 리바인딩 및 캐싱 ([794ea33](https://github.com/oneulddu/Retrine/commit/794ea33781baee761f2696a74236a397569d8386))
* 가사 렌더링·애니메이션 커버·아티스트 블러·UI 스크롤 최적화 ([0fd525e](https://github.com/oneulddu/Retrine/commit/0fd525edda1049597f4890d623c7f23f2e2d0a76))
* 빌드·저장소 검사·하네스 실행 속도 최적화 ([ceb4a75](https://github.com/oneulddu/Retrine/commit/ceb4a75a2e855cec77fec8365fe842ea0a060483))
* 설정 진입 시 objc_getClassList 메인 스레드 hang 제거 ([0aee76e](https://github.com/oneulddu/Retrine/commit/0aee76e6046ff774d51dc989dce492c996d19205))
* 설정 화면·검색·WireGuard 설정 UI 핫패스 최적화 ([c89999e](https://github.com/oneulddu/Retrine/commit/c89999e9008bc1fbfc089c3777dcc349b02d49f2))
* 저장소·파서·캐시맵·AppGroups·LiveActivity 병목 최적화 ([7f301dd](https://github.com/oneulddu/Retrine/commit/7f301dd2f4746c470b196e50433b5aeef01a4e30))

<!-- en -->
**English**

### Fixes

* Restore 5 CI harnesses following changes in [#151](https://github.com/oneulddu/Retrine/issues/151) ([f59c9fc](https://github.com/oneulddu/Retrine/commit/f59c9fcd92b533d5c8c01ff8b4e7e1bcee05edb8))
* Adjusted mixer token bucket limits to prevent stuttering when playing above 1.2x speed ([cfe62ee](https://github.com/oneulddu/Retrine/commit/cfe62ee9e53f67472a8250a236b10d6642032907))
* Resolved infinite layout loops when opening the AI DJ player ([8e399fc](https://github.com/oneulddu/Retrine/commit/8e399fc924c5a344eab7464fcca3326044410a88))
* Fix temporary binary directory leak in extract-flags ([3053c90](https://github.com/oneulddu/Retrine/commit/3053c9048185364a3f3c3bcb2f64205664402e87))
* Unified all binaries in field-check.sh into .app bundles ([04cc237](https://github.com/oneulddu/Retrine/commit/04cc23760ea6ef2df36d1d8e904d75af814210ba))
* Restore harness plan audit by removing triple quotes from floating-pills-check.sh ([4b78388](https://github.com/oneulddu/Retrine/commit/4b78388162a5dc4135b3049a6a84724e9c4fc554))
* Fixed iOS 18 navigation bar class, back button, and artist like clipping. ([#142](https://github.com/oneulddu/Retrine/issues/142)) ([8d04ba4](https://github.com/oneulddu/Retrine/commit/8d04ba41572cf29b0c736fd59ab52794521b28bb))
* Used Spotify integration option requests for repeated Live Activity transitions ([e214674](https://github.com/oneulddu/Retrine/commit/e21467414045ae577c0dd8b3b166e3a821b6b056))
* Prevented Live Activity idle re-ticks and improved queue display metadata comparisons ([5ec9ef8](https://github.com/oneulddu/Retrine/commit/5ec9ef80fd6b7dbf9f355dfe817e822452ff14c8))
* Filtered Live Activities to prevent re-triggering on unchanged player reports ([011538b](https://github.com/oneulddu/Retrine/commit/011538b6237c061fd4c686e0990bfa040be7346c))
* Extract occlusion state declaration from the lyric preview margin harness ([c39f295](https://github.com/oneulddu/Retrine/commit/c39f2953f3cec4439ef5842dd3b683d0b1faf75c))
* Added offline lyrics saving for downloaded Pixie songs ([bed5796](https://github.com/oneulddu/Retrine/commit/bed5796142255907034c66e3cbcc53a21a4877bb))
* Removed collection-level aborts during Pixie offline lyrics deletion validation ([62be844](https://github.com/oneulddu/Retrine/commit/62be8448fa42f84c1228d90639a7323ce8a1001e))
* Pinned the Pixie offline lyrics deletion generation to the time of request ([b8a7630](https://github.com/oneulddu/Retrine/commit/b8a76309542237ae08758e9c6c546628a570ba1c))
* Enhanced deletion validation, generation invalidation, and lock resumption for Pixie offline lyrics ([ef2e651](https://github.com/oneulddu/Retrine/commit/ef2e6515d747c0ac718f5eca4171e669e049b41c))
* Released the controller and capped download spinner refresh rates when exiting landscape lyrics ([ca0d452](https://github.com/oneulddu/Retrine/commit/ca0d4524cd3c4f8de8f1c4c7176e08264862b42d))
* Improved offline transitions and cover art spacing in landscape and wide lyrics views ([f2f9609](https://github.com/oneulddu/Retrine/commit/f2f96091c2d40db94bead2b87c4bf29d896205d8))
* Cleaned up 50ms lyric jitter, marquee phase, and App Group failure handling ([#151](https://github.com/oneulddu/Retrine/issues/151)) ([d6ca572](https://github.com/oneulddu/Retrine/commit/d6ca572d7d2185f86d5f59fdecf2b30ade7f1659))
* Restored full cover art size when one-line lyrics is disabled ([22e1844](https://github.com/oneulddu/Retrine/commit/22e1844082fb6204383503b1d40eb4f3d15252f1))
* Prevented temporary lyrics occlusion from altering cover layout positioning ([f97748c](https://github.com/oneulddu/Retrine/commit/f97748c9b998491ff3cfe33cf73cfb6352606f7e))
* Ensured cover art returns to its original size upon closing lyrics ([f03f361](https://github.com/oneulddu/Retrine/commit/f03f361a1a085e1e4508b0cf57243ca9f9ef0afe))
* Apply top result color even when search suggestions are visible ([#153](https://github.com/oneulddu/Retrine/issues/153)) ([1da0dcb](https://github.com/oneulddu/Retrine/commit/1da0dcb89af151ea9423584c8b5dbed43e9fc763))
* Cleaned up inactive audio routes, duplicate output monitoring, and lossless silence transitions ([#151](https://github.com/oneulddu/Retrine/issues/151)) ([7cadf89](https://github.com/oneulddu/Retrine/commit/7cadf89fae687911c482660ec9a35fac47c110a3))
* Enhanced floating fade and occlusion state synchronization during mode transitions and lyrics opening ([4b8daaf](https://github.com/oneulddu/Retrine/commit/4b8daaf5f36fc238d24f6bdbbdc98c975b304f70))
* Re-fetch background lyric word sync and block settings preview activation ([#147](https://github.com/oneulddu/Retrine/issues/147)) ([cb3cac0](https://github.com/oneulddu/Retrine/commit/cb3cac0076b542b17f094bf57d14e2b01620c07f))
* Cleaned up background lyric lookup, disconnect retries, cancellation, and 429 isolation ([#151](https://github.com/oneulddu/Retrine/issues/151)) ([cc9f49e](https://github.com/oneulddu/Retrine/commit/cc9f49e0938525f0025e7d3b38b944b1435b601b))
* Reduced background audio, network, and inactive player UI operations. ([#146](https://github.com/oneulddu/Retrine/issues/146)) ([6bc1150](https://github.com/oneulddu/Retrine/commit/6bc1150bbb6dc266c44386d9014cea92b32a4e98))
* Paused Spotify lyric clock and lyric layout during inactivity ([#151](https://github.com/oneulddu/Retrine/issues/151)) ([f7432bc](https://github.com/oneulddu/Retrine/commit/f7432bcb58d40b814f13fa5547778b410ea730d3))
* Added a driver gain command to mute simulator tests ([24bdf0a](https://github.com/oneulddu/Retrine/commit/24bdf0a9b9f6ccaec5e7b915b1501082ad2ec9a1))
* Improved stability for artwork and animated cover lookup, matching, and recovery. ([94f93b8](https://github.com/oneulddu/Retrine/commit/94f93b87052b599aa493a035862302a03c564f0d))
* Updated thumbnails and background colors when switching tracks with offline lyrics open ([e5738de](https://github.com/oneulddu/Retrine/commit/e5738de4ef82b857fa6358338f0675a0a8558a8f))
* Allowed the lyrics button to open lyrics while offline ([5424fe3](https://github.com/oneulddu/Retrine/commit/5424fe390889e2c61ede85e167efde480dbd761f))
* Deferred redrawing hidden queue buttons upon completing DJ set transitions while locked ([93496d8](https://github.com/oneulddu/Retrine/commit/93496d84a957e1ebcbe31cace417bbb21d5fe863))
* Redesigned player with a unified layout for AI DJ, music videos, and podcasts. ([#149](https://github.com/oneulddu/Retrine/issues/149)) ([398c0aa](https://github.com/oneulddu/Retrine/commit/398c0aa4e378cbb098549c2a947fc24e0fca91ec))
* Restored buttons and icons when switching between audio and music video in the redesigned player ([458a054](https://github.com/oneulddu/Retrine/commit/458a0544021acc51c71de53b0019e0062af9f82e))
* Cover seat reservation re-entrancy and CI harness stub restoration ([4b4d8e0](https://github.com/oneulddu/Retrine/commit/4b4d8e050d2202d628be289454e6df0387a86c94))
* Reduce background tasks while the screen is off ([#151](https://github.com/oneulddu/Retrine/issues/151)) ([2ed8d66](https://github.com/oneulddu/Retrine/commit/2ed8d6630077531221180f49f092f7629a3da26e))

### Performance

* Generation-based dyld image lookup caching for OfflineCompanion ([e62a4c9](https://github.com/oneulddu/Retrine/commit/e62a4c90bea4415399928c58160943ba1971a494))
* Hot-path lookup caching for SGPrefs, SGLocalize, and SGGlass ([379eddc](https://github.com/oneulddu/Retrine/commit/379eddcf5bc1319a1c0cf58a6543fc8407b63895))
* Per-image Mach-O batch rebinding and caching in SGRebind ([794ea33](https://github.com/oneulddu/Retrine/commit/794ea33781baee761f2696a74236a397569d8386))
* Optimized lyrics rendering, animated covers, artist blur, and UI scrolling ([0fd525e](https://github.com/oneulddu/Retrine/commit/0fd525edda1049597f4890d623c7f23f2e2d0a76))
* Optimized build, repository check, and test harness execution speeds ([ceb4a75](https://github.com/oneulddu/Retrine/commit/ceb4a75a2e855cec77fec8365fe842ea0a060483))
* Fixed main thread hang in objc_getClassList when entering Settings. ([0aee76e](https://github.com/oneulddu/Retrine/commit/0aee76e6046ff774d51dc989dce492c996d19205))
* Hot-path optimizations for Settings, Search, and WireGuard configuration UI ([c89999e](https://github.com/oneulddu/Retrine/commit/c89999e9008bc1fbfc089c3777dcc349b02d49f2))
* Bottleneck optimizations for storage, parsers, cache maps, App Groups, and Live Activities ([7f301dd](https://github.com/oneulddu/Retrine/commit/7f301dd2f4746c470b196e50433b5aeef01a4e30))

## [1.0.1-beta.14](https://github.com/oneulddu/Retrine/compare/v1.0.1-beta.13...v1.0.1-beta.14) (2026-12-08)


### Fixes

* iOS 26 미만 레거시 글래스 제목 가림과 뒤로 버튼 타원 깨짐 수정 ([#142](https://github.com/oneulddu/Retrine/issues/142)) ([6c27f91](https://github.com/oneulddu/Retrine/commit/6c27f91e62dff332c34ea1e35f13eec81c5614b4))
* QQ·NetEase 가사, 플레이어 메뉴 아이콘, 설정 지연 수정 ([#145](https://github.com/oneulddu/Retrine/issues/145)) ([33b48dc](https://github.com/oneulddu/Retrine/commit/33b48dc3abe56f3dc4f9694b320da0c0eaf8815f))
* 가사 화면 꺼짐 방지 재고정 및 설정 검색 진입 시 New 배지 해제 ([25dfe23](https://github.com/oneulddu/Retrine/commit/25dfe23b5c71dedf0aac8f16c3b22ec8013da589))
* 글꼴 가져오기 선택 창을 복사 모드로 전환해 파일 전달 호환성 개선 ([#142](https://github.com/oneulddu/Retrine/issues/142)) ([3c35bef](https://github.com/oneulddu/Retrine/commit/3c35bef4d8da5ec465db8c21b17a33d539e9f9bb))
* 글꼴 가져오기에서 선택 창 닫힘과 알림 표시 순서 수정 ([#142](https://github.com/oneulddu/Retrine/issues/142)) ([e7819ee](https://github.com/oneulddu/Retrine/commit/e7819ee93213297730e6580ee53d8c3d08f02217))
* 백그라운드 재생 시 가사·방향 센서·재생 횟수·리포트 유휴 작업 축소 ([#144](https://github.com/oneulddu/Retrine/issues/144)) ([64adb3d](https://github.com/oneulddu/Retrine/commit/64adb3ddf582aa88016f57917d6e0e23e13d7d09))
* 아티스트 로고 읽기 격리 회귀 및 CI 하네스 5건 수정 ([396f05c](https://github.com/oneulddu/Retrine/commit/396f05c439db00b52d4d7ee704a4548c321ecc0a))
* 아티스트·플레이리스트 하단 페이드, 이모지 틴트, 재생 표시 정렬 수정 ([#143](https://github.com/oneulddu/Retrine/issues/143)) ([a6bf4db](https://github.com/oneulddu/Retrine/commit/a6bf4dbc5729016de41f3fc694bed7b0c9f24bd3))
* 앨범 스크롤 흐림·콜드 스타트 배치·재생 바 끝단·플루이드 전환 개선 ([#143](https://github.com/oneulddu/Retrine/issues/143)) ([141bbe0](https://github.com/oneulddu/Retrine/commit/141bbe0753904ef87e2a4a0bd74a0449915fb654))
* 앨범 트랙 번호 재생 표시 겹침 수정 및 보조 투명도 적용 ([#140](https://github.com/oneulddu/Retrine/issues/140)) ([7066965](https://github.com/oneulddu/Retrine/commit/706696533eeddac1329f0d0378cf860b75642829))
* 재설계 라이브러리 생성 시트에서 이름 입력 화면이 1초 뒤 닫히는 문제 수정 ([#137](https://github.com/oneulddu/Retrine/issues/137)) ([7b1f479](https://github.com/oneulddu/Retrine/commit/7b1f4792431cf3d82c6e1192881eeca29f8af3ff))
* 재설계 쇼 컨트롤·필터 배경·앨범 자막·재생 행 틴트·iPad ⋯ 위치 보강 ([9718676](https://github.com/oneulddu/Retrine/commit/9718676b350ffdf40ca1024d0d3151aaf3b3735b))
* 재설계 플레이리스트 스크롤 나란히 배치 이탈·상단 클리핑 수정 ([09664dc](https://github.com/oneulddu/Retrine/commit/09664dc048b8d49a96637404b46e5f16e2aa777f))
* 재설계 플레이리스트 저장 표시에도 화면 모양 저장 표시 설정 적용 ([#139](https://github.com/oneulddu/Retrine/issues/139)) ([a9a192c](https://github.com/oneulddu/Retrine/commit/a9a192c340a66089b1fcdf28229b8e4495af3685))
* 재설계 홈 팔로잉·커버 틴트·대본 버튼·강조색 글래스·로고 배경 제거·출력별 내장 프리셋 추가 ([cacf5c4](https://github.com/oneulddu/Retrine/commit/cacf5c4f3f70f6c2a24029b5d9f7d12c7faf98d1))
* 중국어 가사 한자 매칭 보강 및 오프라인 가사 캐시 신선도·선택 서명 추가 ([e517d0d](https://github.com/oneulddu/Retrine/commit/e517d0d38e812a5a5e28a10061fa12845787cf11))

<!-- en -->
**English**

### Fixes

* Fixed legacy glass title occlusion and back button oval clipping on iOS versions below 26 ([#142](https://github.com/oneulddu/Retrine/issues/142)) ([6c27f91](https://github.com/oneulddu/Retrine/commit/6c27f91e62dff332c34ea1e35f13eec81c5614b4))
* Fixed QQ·NetEase lyrics, player menu icons, and settings delay ([#145](https://github.com/oneulddu/Retrine/issues/145)) ([33b48dc](https://github.com/oneulddu/Retrine/commit/33b48dc3abe56f3dc4f9694b320da0c0eaf8815f))
* Restored lyrics screen sleep prevention and cleared the New badge upon entering Settings Search ([25dfe23](https://github.com/oneulddu/Retrine/commit/25dfe23b5c71dedf0aac8f16c3b22ec8013da589))
* Switched the font import picker to copy mode to improve file transfer compatibility ([#142](https://github.com/oneulddu/Retrine/issues/142)) ([3c35bef](https://github.com/oneulddu/Retrine/commit/3c35bef4d8da5ec465db8c21b17a33d539e9f9bb))
* Fixed the order of picker dismissal and alert display during font import ([#142](https://github.com/oneulddu/Retrine/issues/142)) ([e7819ee](https://github.com/oneulddu/Retrine/commit/e7819ee93213297730e6580ee53d8c3d08f02217))
* Reduced idle tasks for lyrics, orientation sensor, play count, and reports during background playback. ([#144](https://github.com/oneulddu/Retrine/issues/144)) ([64adb3d](https://github.com/oneulddu/Retrine/commit/64adb3ddf582aa88016f57917d6e0e23e13d7d09))
* Fixed artist logo read isolation regression and 5 CI harness issues ([396f05c](https://github.com/oneulddu/Retrine/commit/396f05c439db00b52d4d7ee704a4548c321ecc0a))
* Fixed artist and playlist bottom fade, emoji tint, and playback indicator alignment. ([#143](https://github.com/oneulddu/Retrine/issues/143)) ([a6bf4db](https://github.com/oneulddu/Retrine/commit/a6bf4dbc5729016de41f3fc694bed7b0c9f24bd3))
* Improved album scroll blur, cold start layout, playback bar ends, and fluid transitions. ([#143](https://github.com/oneulddu/Retrine/issues/143)) ([141bbe0](https://github.com/oneulddu/Retrine/commit/141bbe0753904ef87e2a4a0bd74a0449915fb654))
* Fixed playback indicator overlapping album track numbers and applied secondary opacity ([#140](https://github.com/oneulddu/Retrine/issues/140)) ([7066965](https://github.com/oneulddu/Retrine/commit/706696533eeddac1329f0d0378cf860b75642829))
* Fixed an issue in the redesigned library creation sheet where the name input screen closed after 1 second ([#137](https://github.com/oneulddu/Retrine/issues/137)) ([7b1f479](https://github.com/oneulddu/Retrine/commit/7b1f4792431cf3d82c6e1192881eeca29f8af3ff))
* Polished redesigned show controls, filter backgrounds, album subtitles, playback row tint, and iPad ⋯ positioning ([9718676](https://github.com/oneulddu/Retrine/commit/9718676b350ffdf40ca1024d0d3151aaf3b3735b))
* Fixed side-by-side scroll misalignment and top clipping in the redesigned playlist. ([09664dc](https://github.com/oneulddu/Retrine/commit/09664dc048b8d49a96637404b46e5f16e2aa777f))
* Applied the saved indicator display setting to redesigned playlist saved indicators ([#139](https://github.com/oneulddu/Retrine/issues/139)) ([a9a192c](https://github.com/oneulddu/Retrine/commit/a9a192c340a66089b1fcdf28229b8e4495af3685))
* Added redesigned Home Following, cover tint, script button, accent glass, logo background removal, and per-output built-in presets ([cacf5c4](https://github.com/oneulddu/Retrine/commit/cacf5c4f3f70f6c2a24029b5d9f7d12c7faf98d1))
* Improved Chinese Hanzi lyric matching, and added offline lyric cache freshness and selection signatures ([e517d0d](https://github.com/oneulddu/Retrine/commit/e517d0d38e812a5a5e28a10061fa12845787cf11))

## [1.0.1-beta.13](https://github.com/oneulddu/Retrine/compare/v1.0.1-beta.12...v1.0.1-beta.13) (2026-12-07)


### Fixes

* Connect 경로·음량 드래그·시트 가림 경계 조건 보강 ([#131](https://github.com/oneulddu/Retrine/issues/131)) ([bc70f76](https://github.com/oneulddu/Retrine/commit/bc70f763e43b34f8077cc4dd6d87a7ee6765e8aa))
* Connect 화면에서 기기 연결이 끊길 때 Spotify의 이전 기기 그림이 잠깐 비치지 않게 함 ([5e60272](https://github.com/oneulddu/Retrine/commit/5e60272f58b9a85dd12491898c0dcce84df71c40))
* Connect 화면에서 재생 표시를 겹친 뷰마다 따로 세어 기기 그림을 바꾸지 못하던 문제 수정 ([02383ca](https://github.com/oneulddu/Retrine/commit/02383ca9a62e24980cace7c98d4696ddb3b65e89))
* Connect 화면에서 재생이 멈춰 재생 표시가 없을 때도 기기 그림을 바꾸게 함 ([2c2caf1](https://github.com/oneulddu/Retrine/commit/2c2caf12c8dce592a6b0298fd2b7d83ad6ef8eab))
* DJ 이전 곡 복귀 후 원곡 건너뜀과 대기열 표시 누락 수정 ([#124](https://github.com/oneulddu/Retrine/issues/124)) ([0debd67](https://github.com/oneulddu/Retrine/commit/0debd676fdc754cc3f7a59ce65abaf504d9989bf))
* DJ 큐 훅이 일반 Spotify 큐의 곡 재정렬을 막는 문제 수정 ([#125](https://github.com/oneulddu/Retrine/issues/125)) ([687e80e](https://github.com/oneulddu/Retrine/commit/687e80e2d75aa335d4a1f59339200d142b9886d2))
* explicit·clean 쌍 앨범의 애니메이션 커버 누락 수정 ([#133](https://github.com/oneulddu/Retrine/issues/133)) ([5ad0c92](https://github.com/oneulddu/Retrine/commit/5ad0c9218a39eef061f8a81d5f918f541fe3188f))
* iOS 26 미만 Home 피드 inset 계산에 UIKit 자동 조정 반영 ([3450ea1](https://github.com/oneulddu/Retrine/commit/3450ea14086b08f39107d9a9b92bc43f45ff1ac4))
* iOS 26 미만 Legacy Glass 컨트롤·알림·시트·드롭다운 메뉴 추가 ([#136](https://github.com/oneulddu/Retrine/issues/136)) ([5dd971c](https://github.com/oneulddu/Retrine/commit/5dd971c39bf6bd879b1779c00517f25c3e57941c))
* iOS 26 미만 Legacy Glass 탭바 2.0과 미니플레이어 모프 전환 추가 ([#136](https://github.com/oneulddu/Retrine/issues/136)) ([c3ed4bd](https://github.com/oneulddu/Retrine/commit/c3ed4bd5d72cca8bfb0e82232e921f1a8b31587d))
* iOS 26 미만 Legacy Glass 헤더·보조 페이지 및 Home 레이아웃 안전성 개선 ([#136](https://github.com/oneulddu/Retrine/issues/136)) ([5cde946](https://github.com/oneulddu/Retrine/commit/5cde9469a7609bd41f6acc05a82ec0b424b8ed29))
* iOS 26 미만 Legacy Liquid Glass 기반과 시작·백업 복구 추가 ([#136](https://github.com/oneulddu/Retrine/issues/136)) ([6f2dd18](https://github.com/oneulddu/Retrine/commit/6f2dd1861101f9f8c5459589b4572e6f2695c903))
* NetEase·QQ Music 가사 검색·조회 오류 수정 ([#126](https://github.com/oneulddu/Retrine/issues/126)) ([0dabe8b](https://github.com/oneulddu/Retrine/commit/0dabe8ba454aa15af727999bf40bca5dc8912f83))
* 애니메이션 커버 바 KVO 교착 및 페이드 깜빡임 수정 ([13d2c6b](https://github.com/oneulddu/Retrine/commit/13d2c6ba5355aca84a0bfebc5ff61a1c0c8f85e1))
* 음악 앱이 모델로 그리는 Apple 기기(EarPods, 보청 모드 AirPods, iPhone·iPad·Mac·Studio Display)도 Connect 화면에 제품 그림으로 보이게 함 ([fab7be2](https://github.com/oneulddu/Retrine/commit/fab7be21fb3f8b5e73b89727d4e8aa61e40c23f1))
* 이름을 바꾼 AirPods에서 하단 출력 그림이 일반 스피커로 비치던 문제 수정 ([#131](https://github.com/oneulddu/Retrine/issues/131)) ([76d3cfa](https://github.com/oneulddu/Retrine/commit/76d3cfab87831cb2b90a2823d0860a220e7f3962))
* 재설계 가사에 백킹 보컬 타이밍 표시 옵션 추가 ([#135](https://github.com/oneulddu/Retrine/issues/135)) ([2d0030f](https://github.com/oneulddu/Retrine/commit/2d0030f840f58cc612227f6254298f846aeaf8f5))
* 재설계 앨범 페이지 세로 애니메이션 커버 헤더 공간 확장 ([#132](https://github.com/oneulddu/Retrine/issues/132)) ([51ff511](https://github.com/oneulddu/Retrine/commit/51ff511fcd09cd0b68f830daa030affe2001f0ec))
* 재설계 앨범 페이지 애니메이션 커버 상단 정렬 ([#132](https://github.com/oneulddu/Retrine/issues/132)) ([dab90b7](https://github.com/oneulddu/Retrine/commit/dab90b70b2eda90fd8e5d70f229363628cfc06c1))
* 재설계 저장 표시에 하트 모양 추가 ([#130](https://github.com/oneulddu/Retrine/issues/130)) ([358fe57](https://github.com/oneulddu/Retrine/commit/358fe57150e01880ae862660f5ba1685581aedf2))
* 재설계 플레이어 기기 아이콘 깜빡임 및 일반 블루투스 고착 수정 ([#131](https://github.com/oneulddu/Retrine/issues/131)) ([ae3c962](https://github.com/oneulddu/Retrine/commit/ae3c962e0af9bc4510c4ac0027e87691db79cb36))
* 재설계 플레이어 메뉴 구성 편집과 메뉴 아이콘 토글 추가 ([#127](https://github.com/oneulddu/Retrine/issues/127)) ([c7d4707](https://github.com/oneulddu/Retrine/commit/c7d47073300580a7d5199b334ce0e4f3286080d8))
* 재설계 플레이어 추가 버튼 모양 선택(별·Spotify 체크·하트) 추가 ([#130](https://github.com/oneulddu/Retrine/issues/130)) ([174ce11](https://github.com/oneulddu/Retrine/commit/174ce1103bdfccb2b021aa30908070e548c82f2b))
* 카플레이 출력일 때 하단 출력 버튼과 Connect 화면에 자동차 대신 카플레이 그림을 쓰고 누를 때 자동차가 비치지 않게 함 ([b78190a](https://github.com/oneulddu/Retrine/commit/b78190a80a7dfa64988761128888bb53a77cde08))
* 카플레이처럼 기기 음량을 쓸 수 없는 경로에서 플레이어 음량 바가 사라지지 않고 잠긴 채 보이게 함 ([33ec9ae](https://github.com/oneulddu/Retrine/commit/33ec9ae876fc857f03bf38473d8b9781219afe57))
* 컨트롤 숨기기(제목 유지)로 가사만 남을 때 제목·커버가 위로 밀려나지 않게 고정 ([5af7b30](https://github.com/oneulddu/Retrine/commit/5af7b3087679344ee2b4cf64b88efd7260a1c988))

<!-- en -->
**English**

### Fixes

* Hardened edge cases for Connect routing, volume dragging, and sheet occlusion ([#131](https://github.com/oneulddu/Retrine/issues/131)) ([bc70f76](https://github.com/oneulddu/Retrine/commit/bc70f763e43b34f8077cc4dd6d87a7ee6765e8aa))
* Prevented Spotify's previous device glyph from flashing briefly when a device disconnects on the Connect screen ([5e60272](https://github.com/oneulddu/Retrine/commit/5e60272f58b9a85dd12491898c0dcce84df71c40))
* Fixed device glyphs not updating on the Connect screen when overlapping views counted playback indicators separately ([02383ca](https://github.com/oneulddu/Retrine/commit/02383ca9a62e24980cace7c98d4696ddb3b65e89))
* Updated device glyphs on the Connect screen even when playback is paused and no playback indicator is shown ([2c2caf1](https://github.com/oneulddu/Retrine/commit/2c2caf12c8dce592a6b0298fd2b7d83ad6ef8eab))
* Fixed skipping the original track and missing queue display after returning to a previous AI DJ track ([#124](https://github.com/oneulddu/Retrine/issues/124)) ([0debd67](https://github.com/oneulddu/Retrine/commit/0debd676fdc754cc3f7a59ce65abaf504d9989bf))
* Fixed the AI DJ queue hook blocking track reordering in the standard Spotify queue ([#125](https://github.com/oneulddu/Retrine/issues/125)) ([687e80e](https://github.com/oneulddu/Retrine/commit/687e80e2d75aa335d4a1f59339200d142b9886d2))
* Fixed missing animated covers on explicit/clean paired albums ([#133](https://github.com/oneulddu/Retrine/issues/133)) ([5ad0c92](https://github.com/oneulddu/Retrine/commit/5ad0c9218a39eef061f8a81d5f918f541fe3188f))
* Accounted for UIKit automatic inset adjustments in Home feed inset calculations below iOS 26 ([3450ea1](https://github.com/oneulddu/Retrine/commit/3450ea14086b08f39107d9a9b92bc43f45ff1ac4))
* Added Legacy Glass controls, alerts, sheets, and dropdown menus for iOS versions below 26 ([#136](https://github.com/oneulddu/Retrine/issues/136)) ([5dd971c](https://github.com/oneulddu/Retrine/commit/5dd971c39bf6bd879b1779c00517f25c3e57941c))
* Added Legacy Glass Tab Bar 2.0 and mini player morph transitions for iOS versions below 26 ([#136](https://github.com/oneulddu/Retrine/issues/136)) ([c3ed4bd](https://github.com/oneulddu/Retrine/commit/c3ed4bd5d72cca8bfb0e82232e921f1a8b31587d))
* Improved Legacy Glass headers, secondary pages, and Home layout safety below iOS 26 ([#136](https://github.com/oneulddu/Retrine/issues/136)) ([5cde946](https://github.com/oneulddu/Retrine/commit/5cde9469a7609bd41f6acc05a82ec0b424b8ed29))
* Added Legacy Liquid Glass foundation with launch and backup recovery for iOS versions below 26 ([#136](https://github.com/oneulddu/Retrine/issues/136)) ([6f2dd18](https://github.com/oneulddu/Retrine/commit/6f2dd1861101f9f8c5459589b4572e6f2695c903))
* Fixed NetEase and QQ Music lyrics search and lookup errors ([#126](https://github.com/oneulddu/Retrine/issues/126)) ([0dabe8b](https://github.com/oneulddu/Retrine/commit/0dabe8ba454aa15af727999bf40bca5dc8912f83))
* Fixed animated cover bar KVO deadlock and fade flicker ([13d2c6b](https://github.com/oneulddu/Retrine/commit/13d2c6ba5355aca84a0bfebc5ff61a1c0c8f85e1))
* Displayed product glyphs on the Connect screen for additional Apple devices modeled by the Music app (EarPods, Hearing Aid AirPods, iPhone, iPad, Mac, and Studio Display) ([fab7be2](https://github.com/oneulddu/Retrine/commit/fab7be21fb3f8b5e73b89727d4e8aa61e40c23f1))
* Fixed renamed AirPods showing a generic speaker icon in the footer output button ([#131](https://github.com/oneulddu/Retrine/issues/131)) ([76d3cfa](https://github.com/oneulddu/Retrine/commit/76d3cfab87831cb2b90a2823d0860a220e7f3962))
* Added a backing vocal timing display option to redesigned lyrics ([#135](https://github.com/oneulddu/Retrine/issues/135)) ([2d0030f](https://github.com/oneulddu/Retrine/commit/2d0030f840f58cc612227f6254298f846aeaf8f5))
* Expanded portrait animated cover header space on the redesigned album page ([#132](https://github.com/oneulddu/Retrine/issues/132)) ([51ff511](https://github.com/oneulddu/Retrine/commit/51ff511fcd09cd0b68f830daa030affe2001f0ec))
* Aligned animated covers to the top on the redesigned album page ([#132](https://github.com/oneulddu/Retrine/issues/132)) ([dab90b7](https://github.com/oneulddu/Retrine/commit/dab90b70b2eda90fd8e5d70f229363628cfc06c1))
* Added a heart shape option for redesigned saved indicators ([#130](https://github.com/oneulddu/Retrine/issues/130)) ([358fe57](https://github.com/oneulddu/Retrine/commit/358fe57150e01880ae862660f5ba1685581aedf2))
* Fixed redesigned player device icon flicker and getting stuck on the generic Bluetooth icon ([#131](https://github.com/oneulddu/Retrine/issues/131)) ([ae3c962](https://github.com/oneulddu/Retrine/commit/ae3c962e0af9bc4510c4ac0027e87691db79cb36))
* Added redesigned player menu customization and a menu icon toggle ([#127](https://github.com/oneulddu/Retrine/issues/127)) ([c7d4707](https://github.com/oneulddu/Retrine/commit/c7d47073300580a7d5199b334ce0e4f3286080d8))
* Added shape selection (star, Spotify check, heart) for the redesigned player add button ([#130](https://github.com/oneulddu/Retrine/issues/130)) ([174ce11](https://github.com/oneulddu/Retrine/commit/174ce1103bdfccb2b021aa30908070e548c82f2b))
* Showed the CarPlay glyph instead of a car icon on the footer output button and Connect screen when playing via CarPlay, preventing the car icon from flashing on tap ([b78190a](https://github.com/oneulddu/Retrine/commit/b78190a80a7dfa64988761128888bb53a77cde08))
* Kept the player volume bar visible in a locked state instead of hiding it on routes without device volume control such as CarPlay ([33ec9ae](https://github.com/oneulddu/Retrine/commit/33ec9ae876fc857f03bf38473d8b9781219afe57))
* Prevented the title and cover from shifting upward when only lyrics remain in Hide Controls (Keep Title) mode ([5af7b30](https://github.com/oneulddu/Retrine/commit/5af7b3087679344ee2b4cf64b88efd7260a1c988))

## [1.0.1-beta.12](https://github.com/oneulddu/Retrine/compare/v1.0.1-beta.11...v1.0.1-beta.12) (2026-12-05)


### Fixes

* Apple 기기 그림 권한·동시성·Connect 시트·하네스 보완 ([#122](https://github.com/oneulddu/Retrine/issues/122)) ([adce64c](https://github.com/oneulddu/Retrine/commit/adce64c3830c164fe5958b883ad5f307eefbbe5f))
* DJ 이전 곡 복귀 및 대기열 전달·복구 수정 ([#124](https://github.com/oneulddu/Retrine/issues/124)) ([9a725ff](https://github.com/oneulddu/Retrine/commit/9a725ff5deda26876e3c11d07a993dac5b2266e3))
* Fluid 배경의 visibleRect를 렌더 영역에 맞춰 잘림 수정 ([#106](https://github.com/oneulddu/Retrine/issues/106)) ([#110](https://github.com/oneulddu/Retrine/issues/110)) ([219308e](https://github.com/oneulddu/Retrine/commit/219308e1d52e52b53f51f1e09c5ffe2e7f89d0f6))
* iOS 16 모드 설정 진입 시 클래스 이름 조회 크래시 수정 ([#120](https://github.com/oneulddu/Retrine/issues/120)) ([610d7c5](https://github.com/oneulddu/Retrine/commit/610d7c52a5b7045b19ed39226f5493c6c5b1fb9e))
* Spotify 9.2.4 WireGuard 타깃 허용 및 검증 반영 ([d961293](https://github.com/oneulddu/Retrine/commit/d9612932d91352aec04c55521a99f5ac53183f21))
* state.reverse 시간순·되감기 경합·재읽기 상한 보완 ([#123](https://github.com/oneulddu/Retrine/issues/123)) ([08b744a](https://github.com/oneulddu/Retrine/commit/08b744a7ff4968eb3f594958cc0ad8d20d057d5d))
* 가로 플레이어가 덮은 세로 플레이어의 배경·클립·시각화 정지 ([#115](https://github.com/oneulddu/Retrine/issues/115)) ([#119](https://github.com/oneulddu/Retrine/issues/119)) ([0b56825](https://github.com/oneulddu/Retrine/commit/0b568256feff4444d8324c68e50cf5be12a1b8ff))
* 가사 열기 전환 중 레이아웃 재진입으로 애니메이션이 건너뛰던 문제 수정 ([#104](https://github.com/oneulddu/Retrine/issues/104)) ([#109](https://github.com/oneulddu/Retrine/issues/109)) ([b3508fe](https://github.com/oneulddu/Retrine/commit/b3508fe26aee2481687f27f152c37a6f706add7d))
* 가사 컨트롤 숨김 시 하단 탭이 탐색 대신 컨트롤을 복귀하도록 수정 ([#112](https://github.com/oneulddu/Retrine/issues/112)) ([#114](https://github.com/oneulddu/Retrine/issues/114)) ([a173722](https://github.com/oneulddu/Retrine/commit/a17372205ea1f7870e02e09ae474ff5ec2382e79))
* 로드된 앨범 트랙 행에서 반복 아티스트 이름이 숨겨지지 않던 문제 수정 ([#108](https://github.com/oneulddu/Retrine/issues/108)) ([#113](https://github.com/oneulddu/Retrine/issues/113)) ([4713794](https://github.com/oneulddu/Retrine/commit/4713794bdfc8f8cf0b6ab51b46c3d2e2771d0f0e))
* 미니 플레이어 축소와 Spotify Mix 글꼴 미적용 수정 ([#107](https://github.com/oneulddu/Retrine/issues/107)) ([#111](https://github.com/oneulddu/Retrine/issues/111)) ([fe8279f](https://github.com/oneulddu/Retrine/commit/fe8279f7819a9f4e8599b87e5957f8e8f597c3b0))
* 일시정지 유지 동시성·게인 분리·전역 훅 제거 및 하네스 보완 ([#123](https://github.com/oneulddu/Retrine/issues/123)) ([2bd04b9](https://github.com/oneulddu/Retrine/commit/2bd04b9ca561942fa708fc5d44cd6c4fb62a0c2b))
* 일시정지 중 다음·이전 곡으로 넘겨도 일시정지를 유지하는 설정 추가 ([#123](https://github.com/oneulddu/Retrine/issues/123)) ([b920ecc](https://github.com/oneulddu/Retrine/commit/b920ecc63841ae37f41eaa73f8b7fdcb1f6dfcac))
* 재설계 푸터 출력 기기 아이콘 갱신·크기·별칭 처리 보완 ([#117](https://github.com/oneulddu/Retrine/issues/117)) ([59b3fd2](https://github.com/oneulddu/Retrine/commit/59b3fd2b666591badf4a19e1ba0040748fd769dc))
* 재설계 플레이어 전환 중 CD 디스크 미표시 수정 ([#121](https://github.com/oneulddu/Retrine/issues/121)) ([547392d](https://github.com/oneulddu/Retrine/commit/547392d0965288d80ed40510bd8facba6886e020))
* 정적 배경 잉크 최종 캡처 경합 및 완료 재샘플링 보완 ([6a524fb](https://github.com/oneulddu/Retrine/commit/6a524fb16f7b1b8dee4af76c8056eb2baf5ab008))
* 탭바 축소 외부 스크롤 빠른 반환 및 부모 해제 크래시 수정 ([dc0d082](https://github.com/oneulddu/Retrine/commit/dc0d08205e8b27203a0de6a8b8d59c0fc809d2fe))
* 플레이어와 Connect 시트에 연결된 Apple 기기의 제품 그림 표시 ([#122](https://github.com/oneulddu/Retrine/issues/122)) ([2d0823f](https://github.com/oneulddu/Retrine/commit/2d0823f8e350639ae5c0e109855f19f03862257f))


### Performance

* DJ 큐·수면 타이머·리캡·Safari 유휴 작업 제거 ([8cb13ec](https://github.com/oneulddu/Retrine/commit/8cb13ec19b5628f2bb795f9a094bfff7e2e5dd74))
* 가사 저장소·PiP·잠금화면·Live Activity 전력 최적화 ([306fc14](https://github.com/oneulddu/Retrine/commit/306fc14ae3b1e5e8220d6d9f293a220595793710))
* 네이티브 화면 CPU 최적화 및 라이프사이클 버그 수정 ([f8a8f25](https://github.com/oneulddu/Retrine/commit/f8a8f254da0b650808e24aa1f7c2a1282599844d))
* 노래방 워커 100 Hz 폴링 제거 및 제어 타이머 파킹 ([8d952bd](https://github.com/oneulddu/Retrine/commit/8d952bd1df71581be81476f2bbf874d91c864601))
* 리디자인 화면 CPU·배터리 최적화 및 검색 탭 전환 수정 ([bbb5e06](https://github.com/oneulddu/Retrine/commit/bbb5e06683e404dcb267b6b27574c8cf5ddb9e2d))
* 무손실 재생 링 폴링 제거 및 스토어 이벤트 전환 ([3fb14e4](https://github.com/oneulddu/Retrine/commit/3fb14e4accea3afa77f560f8f905be2de0cf4ed2))

<!-- en -->
**English**

### Fixes

* Refined Apple device glyph permissions, concurrency, Connect sheet handling, and harness coverage ([#122](https://github.com/oneulddu/Retrine/issues/122)) ([adce64c](https://github.com/oneulddu/Retrine/commit/adce64c3830c164fe5958b883ad5f307eefbbe5f))
* Fixed AI DJ previous-track return and queue forwarding and recovery ([#124](https://github.com/oneulddu/Retrine/issues/124)) ([9a725ff](https://github.com/oneulddu/Retrine/commit/9a725ff5deda26876e3c11d07a993dac5b2266e3))
* Fixed Fluid background clipping by matching visibleRect to the render area ([#106](https://github.com/oneulddu/Retrine/issues/106)) ([#110](https://github.com/oneulddu/Retrine/issues/110)) ([219308e](https://github.com/oneulddu/Retrine/commit/219308e1d52e52b53f51f1e09c5ffe2e7f89d0f6))
* Fixed a crash when looking up class names upon opening Mod Settings on iOS 16 ([#120](https://github.com/oneulddu/Retrine/issues/120)) ([610d7c5](https://github.com/oneulddu/Retrine/commit/610d7c52a5b7045b19ed39226f5493c6c5b1fb9e))
* Allowed Spotify 9.2.4 as a WireGuard target and updated verification status ([d961293](https://github.com/oneulddu/Retrine/commit/d9612932d91352aec04c55521a99f5ac53183f21))
* Refined state.reverse chronological ordering, rewind races, and reread limits ([#123](https://github.com/oneulddu/Retrine/issues/123)) ([08b744a](https://github.com/oneulddu/Retrine/commit/08b744a7ff4968eb3f594958cc0ad8d20d057d5d))
* Stopped background, clip, and visualizer rendering on the portrait player while covered by the landscape player ([#115](https://github.com/oneulddu/Retrine/issues/115)) ([#119](https://github.com/oneulddu/Retrine/issues/119)) ([0b56825](https://github.com/oneulddu/Retrine/commit/0b568256feff4444d8324c68e50cf5be12a1b8ff))
* Fixed skipped animations caused by layout re-entry while opening lyrics ([#104](https://github.com/oneulddu/Retrine/issues/104)) ([#109](https://github.com/oneulddu/Retrine/issues/109)) ([b3508fe](https://github.com/oneulddu/Retrine/commit/b3508fe26aee2481687f27f152c37a6f706add7d))
* Restored hidden lyrics controls on bottom tap instead of seeking ([#112](https://github.com/oneulddu/Retrine/issues/112)) ([#114](https://github.com/oneulddu/Retrine/issues/114)) ([a173722](https://github.com/oneulddu/Retrine/commit/a17372205ea1f7870e02e09ae474ff5ec2382e79))
* Fixed repeated artist names not hiding in loaded album track rows ([#108](https://github.com/oneulddu/Retrine/issues/108)) ([#113](https://github.com/oneulddu/Retrine/issues/113)) ([4713794](https://github.com/oneulddu/Retrine/commit/4713794bdfc8f8cf0b6ab51b46c3d2e2771d0f0e))
* Fixed mini player collapsing and missing Spotify Mix font application ([#107](https://github.com/oneulddu/Retrine/issues/107)) ([#111](https://github.com/oneulddu/Retrine/issues/111)) ([fe8279f](https://github.com/oneulddu/Retrine/commit/fe8279f7819a9f4e8599b87e5957f8e8f597c3b0))
* Refined keep-paused-on-skip concurrency, gain isolation, global hook removal, and harness coverage ([#123](https://github.com/oneulddu/Retrine/issues/123)) ([2bd04b9](https://github.com/oneulddu/Retrine/commit/2bd04b9ca561942fa708fc5d44cd6c4fb62a0c2b))
* Added a setting to stay paused when skipping to the next or previous track ([#123](https://github.com/oneulddu/Retrine/issues/123)) ([b920ecc](https://github.com/oneulddu/Retrine/commit/b920ecc63841ae37f41eaa73f8b7fdcb1f6dfcac))
* Improved redesigned footer output device icon updates, sizing, and alias handling ([#117](https://github.com/oneulddu/Retrine/issues/117)) ([59b3fd2](https://github.com/oneulddu/Retrine/commit/59b3fd2b666591badf4a19e1ba0040748fd769dc))
* Fixed missing CD disc during redesigned player transitions ([#121](https://github.com/oneulddu/Retrine/issues/121)) ([547392d](https://github.com/oneulddu/Retrine/commit/547392d0965288d80ed40510bd8facba6886e020))
* Fixed final capture race and completion resampling for static background ink ([6a524fb](https://github.com/oneulddu/Retrine/commit/6a524fb16f7b1b8dee4af76c8056eb2baf5ab008))
* Fixed fast return on external scroll and parent-deallocation crash in tab bar collapse ([dc0d082](https://github.com/oneulddu/Retrine/commit/dc0d08205e8b27203a0de6a8b8d59c0fc809d2fe))
* Displayed connected Apple device product glyphs in the player and Connect sheet ([#122](https://github.com/oneulddu/Retrine/issues/122)) ([2d0823f](https://github.com/oneulddu/Retrine/commit/2d0823f8e350639ae5c0e109855f19f03862257f))

### Performance

* Removed idle work in DJ queue, sleep timer, recap, and Safari integration ([8cb13ec](https://github.com/oneulddu/Retrine/commit/8cb13ec19b5628f2bb795f9a094bfff7e2e5dd74))
* Optimized power usage for lyrics store, PiP, lock screen, and Live Activity ([306fc14](https://github.com/oneulddu/Retrine/commit/306fc14ae3b1e5e8220d6d9f293a220595793710))
* Optimized Native UI CPU usage and fixed lifecycle bugs ([f8a8f25](https://github.com/oneulddu/Retrine/commit/f8a8f254da0b650808e24aa1f7c2a1282599844d))
* Removed 100 Hz polling in the Sing worker and parked its control timer ([8d952bd](https://github.com/oneulddu/Retrine/commit/8d952bd1df71581be81476f2bbf874d91c864601))
* Optimized Redesigned UI CPU and battery usage and fixed Search tab switching ([bbb5e06](https://github.com/oneulddu/Retrine/commit/bbb5e06683e404dcb267b6b27574c8cf5ddb9e2d))
* Removed lossless playback ring polling and switched the store to events ([3fb14e4](https://github.com/oneulddu/Retrine/commit/3fb14e4accea3afa77f560f8f905be2de0cf4ed2))

## [1.0.1-beta.11](https://github.com/oneulddu/Retrine/compare/v1.0.1-beta.10...v1.0.1-beta.11) (2026-12-04)


### Fixes

* AI DJ 대기열·Let DJ Pick 반영 ([47ea193](https://github.com/oneulddu/Retrine/commit/47ea1939c7e7b4de39ed4b9a412f0dd0315fadc1))
* iPad 플레이어 확대 시 카드 높이 유지로 검은 지연 단축 ([#98](https://github.com/oneulddu/Retrine/issues/98)) ([#103](https://github.com/oneulddu/Retrine/issues/103)) ([1bf65be](https://github.com/oneulddu/Retrine/commit/1bf65be2183fba3e8a245b08ad71e55716955415))
* Redesigned 설정 검색창을 아래로 당겨 열도록 변경 ([#101](https://github.com/oneulddu/Retrine/issues/101)) ([#102](https://github.com/oneulddu/Retrine/issues/102)) ([eb2da95](https://github.com/oneulddu/Retrine/commit/eb2da955e744e895bd6803856f8095801a84a5ad))
* Safari 확장의 링크 지원과 1회 자동 열기 보완 ([#100](https://github.com/oneulddu/Retrine/issues/100)) ([38ccf58](https://github.com/oneulddu/Retrine/commit/38ccf5882d79e451780fea4686b52a8825544aec))
* Safari에서 Spotify 링크를 Retrine으로 여는 확장 추가 ([#100](https://github.com/oneulddu/Retrine/issues/100)) ([b67c53c](https://github.com/oneulddu/Retrine/commit/b67c53c8899388e690df522c527f89caff0b6703))
* Spotify 9.2.4 호환·광고·업셀·SongDNA·뮤직비디오 반영 ([4cfffcb](https://github.com/oneulddu/Retrine/commit/4cfffcb73af32dc392d8b7c9a15660c11369d76c))
* 메뉴·헤더 묶음·검색 카메라·Library 만들기·엔티티 정렬·Friday 링 반영 ([d15555a](https://github.com/oneulddu/Retrine/commit/d15555a007c6c0bc3b1503904d94201606487c38))
* 배속·피치 기억 타일·DJ 동작 검색·b18 기능 문서 반영 ([8250d62](https://github.com/oneulddu/Retrine/commit/8250d62ffd7e4f34c7995b0e9446550e4628bf32))
* 푸터 AirPlay·기기 색상·가사 상태·배속/피치 기억 반영 ([19cc206](https://github.com/oneulddu/Retrine/commit/19cc206f38fe44b2f3c173c6bc1fe2897f88f3e2))
* 플레이어를 닫았다 연 뒤 믹스 아트워크 전환 누락 수정 ([#91](https://github.com/oneulddu/Retrine/issues/91)) ([7b8d197](https://github.com/oneulddu/Retrine/commit/7b8d1974b9f30ea2af4b5378ded9aa930b84c2de))

<!-- en -->
**English**

### Fixes

* Added AI DJ queue support and Let DJ Pick ([47ea193](https://github.com/oneulddu/Retrine/commit/47ea1939c7e7b4de39ed4b9a412f0dd0315fadc1))
* Kept player card height steady while expanding on iPad to reduce the black flash ([#98](https://github.com/oneulddu/Retrine/issues/98)) ([#103](https://github.com/oneulddu/Retrine/issues/103)) ([1bf65be](https://github.com/oneulddu/Retrine/commit/1bf65be2183fba3e8a245b08ad71e55716955415))
* Hid the Redesigned settings search bar until pulled down ([#101](https://github.com/oneulddu/Retrine/issues/101)) ([#102](https://github.com/oneulddu/Retrine/issues/102)) ([eb2da95](https://github.com/oneulddu/Retrine/commit/eb2da955e744e895bd6803856f8095801a84a5ad))
* Improved Safari extension link coverage and single automatic handoff ([#100](https://github.com/oneulddu/Retrine/issues/100)) ([38ccf58](https://github.com/oneulddu/Retrine/commit/38ccf5882d79e451780fea4686b52a8825544aec))
* Added a Safari extension to open Spotify links in Retrine ([#100](https://github.com/oneulddu/Retrine/issues/100)) ([b67c53c](https://github.com/oneulddu/Retrine/commit/b67c53c8899388e690df522c527f89caff0b6703))
* Updated compatibility for Spotify 9.2.4 alongside ad, upsell, SongDNA, and music video improvements ([4cfffcb](https://github.com/oneulddu/Retrine/commit/4cfffcb73af32dc392d8b7c9a15660c11369d76c))
* Updated menus, grouped headers, Search camera button, Library Create, entity sorting, and Friday rings ([d15555a](https://github.com/oneulddu/Retrine/commit/d15555a007c6c0bc3b1503904d94201606487c38))
* Added speed and pitch memory tile, DJ action search, and updated feature documentation ([8250d62](https://github.com/oneulddu/Retrine/commit/8250d62ffd7e4f34c7995b0e9446550e4628bf32))
* Updated footer AirPlay route handling, device colors, lyrics state, and per-song speed and pitch memory ([19cc206](https://github.com/oneulddu/Retrine/commit/19cc206f38fe44b2f3c173c6bc1fe2897f88f3e2))
* Fixed missing mix artwork transitions after closing and reopening the player ([#91](https://github.com/oneulddu/Retrine/issues/91)) ([7b8d197](https://github.com/oneulddu/Retrine/commit/7b8d1974b9f30ea2af4b5378ded9aa930b84c2de))

## [1.0.1-beta.10](https://github.com/oneulddu/Retrine/compare/v1.0.1-beta.9...v1.0.1-beta.10) (2026-12-03)


### Fixes

* 가사·대기열 전환을 순차 페이드로, 헤더 위치 조정 ([#95](https://github.com/oneulddu/Retrine/issues/95)) ([b7505a0](https://github.com/oneulddu/Retrine/commit/b7505a0611534c88db648d0e1060f964d4ad1ce5))
* 곡 끝에서 재생 바가 멈추던 문제 수정 ([#96](https://github.com/oneulddu/Retrine/issues/96)) ([9875c2c](https://github.com/oneulddu/Retrine/commit/9875c2c519886a5d748fe690a7e1365e6b28a345))
* 대기열 곡 이동 후 목록이 비어 보이는 문제 수정 ([#87](https://github.com/oneulddu/Retrine/issues/87)) ([20b1929](https://github.com/oneulddu/Retrine/commit/20b1929d874dbe3b115bd0211fc6c7e2e5350da0))
* 대기열 맨 위에서 당길 때 플레이어가 내려가는 문제 수정 ([#93](https://github.com/oneulddu/Retrine/issues/93)) ([d4556ac](https://github.com/oneulddu/Retrine/commit/d4556ac9bf07959d6c0061219367f27cd2e8c688))
* 리디자인 플레이어에 배경·비주얼라이저 통합 시트 추가 ([190913e](https://github.com/oneulddu/Retrine/commit/190913e709cb76ff23e30f973c3239cd783859a7))
* 리디자인 플레이어에 회전 CD 커버 스타일 추가 ([a2a6a8a](https://github.com/oneulddu/Retrine/commit/a2a6a8a2d646698f92bd2fb2811efd2b46fb2ca5))
* 목록과 대기열의 재생 중 막대 표시 추가 ([caecde2](https://github.com/oneulddu/Retrine/commit/caecde208c38ee1873b698576d73661f22f5874e))
* 목록과 재생 화면에도 고른 앨범 커버 표시 ([942e471](https://github.com/oneulddu/Retrine/commit/942e47158eabfc63e055ac32c6e0c6f719499d23))
* 미니 플레이어 아티스트 표시 선택 추가 ([3197210](https://github.com/oneulddu/Retrine/commit/3197210e3145c68d2f57efca91c77108ec045c00))
* 믹스 전환 중 이전 앨범 아트워크가 다시 나타나는 문제 수정 ([#91](https://github.com/oneulddu/Retrine/issues/91)) ([ca93757](https://github.com/oneulddu/Retrine/commit/ca93757c0c7c517bd9dc05d469197b7fd25c65c8))
* 설정 가져오기에서 파일을 골라도 반응이 없던 문제 ([#94](https://github.com/oneulddu/Retrine/issues/94)) ([6e610b8](https://github.com/oneulddu/Retrine/commit/6e610b8b0dc0314494e432a7e3511ac6c2f1cdbd))
* 설정 백업에 오디오 프리셋 포함 ([9f9c166](https://github.com/oneulddu/Retrine/commit/9f9c166df42938bdf245749d2750d2d63e374568))
* 숨은 대기열에 늦게 온 곡 이동 무시 ([#87](https://github.com/oneulddu/Retrine/issues/87)) ([6395e5e](https://github.com/oneulddu/Retrine/commit/6395e5e6f0933df7f43932530e1ccc91c932ead3))
* 아티스트 커스텀 로고와 비파괴 로고 편집기 추가 ([b0c8c71](https://github.com/oneulddu/Retrine/commit/b0c8c71bd80827a8ec7f38d9a89f5e61a98a708a))
* 앨범 커버를 길게 눌러 움직이는 커버 고르기 ([fdb8d00](https://github.com/oneulddu/Retrine/commit/fdb8d009d6abe35f31604e95ecc3f966406b883d))
* 앱 소스 추가에 RyukSign 표시 ([febfbe7](https://github.com/oneulddu/Retrine/commit/febfbe715d74428864405ba366e7c5854b1bc6ea))
* 업데이트 안내의 .deb·다운로드 문구 바로잡기 ([3c5ef6b](https://github.com/oneulddu/Retrine/commit/3c5ef6baf3178a34c29617e1ad384f33ebe56024))
* 업데이트 화면에 앱 소스 추가 버튼 ([9b20dc4](https://github.com/oneulddu/Retrine/commit/9b20dc462e2b860430d447c7524d7504a351d868))
* 오디오 효과에 출력별 좌우 밸런스 추가 ([67748ff](https://github.com/oneulddu/Retrine/commit/67748ffe1cbc055debf33c57964ad4ca8cee1f69))
* 재생 바가 곡 시작과 끝에서 끊기던 문제 수정 ([#96](https://github.com/oneulddu/Retrine/issues/96)) ([c18f148](https://github.com/oneulddu/Retrine/commit/c18f148db599c81664e4d10d52aa866ba23742a9))
* 재생 바와 목록에서 로컬 움직이는 커버 재생 추가 ([6bb8e73](https://github.com/oneulddu/Retrine/commit/6bb8e7316810a97290285c95db600b483921ef59))
* 탭 바 탭별 배치·숨김·이름·아이콘 통합 편집 추가 ([acda6fa](https://github.com/oneulddu/Retrine/commit/acda6fa20c1f3653cc090214151d5ee53e6db0be))
* 플레이어 가사 버튼을 길게 눌러 가사 소스·싱크 열기 ([3e59829](https://github.com/oneulddu/Retrine/commit/3e598291b45059b50521d5ad069bd65973bc3d47))
* 플레이어 재생 바 끝점과 비정사각 커버 표시 수정 ([#94](https://github.com/oneulddu/Retrine/issues/94)) ([aadebe5](https://github.com/oneulddu/Retrine/commit/aadebe5e81bb2a5bc4c97ca16a816b32f0412c29))
* 플레이어를 끌어내릴 때 화면이 통째로 내려가게 ([#95](https://github.com/oneulddu/Retrine/issues/95)) ([54f5319](https://github.com/oneulddu/Retrine/commit/54f5319c158e28d580903531c8cafad184680ddd))

<!-- en -->
**English**

### Fixes

* Lyrics and the queue switch with a sequential fade, and the header moves into place ([#95](https://github.com/oneulddu/Retrine/issues/95)) ([b7505a0](https://github.com/oneulddu/Retrine/commit/b7505a0611534c88db648d0e1060f964d4ad1ce5))
* The progress bar no longer stops short at the end of a song ([#96](https://github.com/oneulddu/Retrine/issues/96)) ([9875c2c](https://github.com/oneulddu/Retrine/commit/9875c2c519886a5d748fe690a7e1365e6b28a345))
* The queue no longer looks empty after moving a song ([#87](https://github.com/oneulddu/Retrine/issues/87)) ([20b1929](https://github.com/oneulddu/Retrine/commit/20b1929d874dbe3b115bd0211fc6c7e2e5350da0))
* Pulling down at the top of the queue no longer lowers the player ([#93](https://github.com/oneulddu/Retrine/issues/93)) ([d4556ac](https://github.com/oneulddu/Retrine/commit/d4556ac9bf07959d6c0061219367f27cd2e8c688))
* A combined background and visualizer sheet in the redesigned player ([190913e](https://github.com/oneulddu/Retrine/commit/190913e709cb76ff23e30f973c3239cd783859a7))
* A spinning CD cover style in the redesigned player ([a2a6a8a](https://github.com/oneulddu/Retrine/commit/a2a6a8a2d646698f92bd2fb2811efd2b46fb2ca5))
* Now-playing bars in lists and the queue ([caecde2](https://github.com/oneulddu/Retrine/commit/caecde208c38ee1873b698576d73661f22f5874e))
* A chosen album cover also shows in lists and the player ([942e471](https://github.com/oneulddu/Retrine/commit/942e47158eabfc63e055ac32c6e0c6f719499d23))
* A choice of how the mini player shows the artist ([3197210](https://github.com/oneulddu/Retrine/commit/3197210e3145c68d2f57efca91c77108ec045c00))
* The previous album artwork no longer reappears during a mix transition ([#91](https://github.com/oneulddu/Retrine/issues/91)) ([ca93757](https://github.com/oneulddu/Retrine/commit/ca93757c0c7c517bd9dc05d469197b7fd25c65c8))
* Picking a file in settings import works again ([#94](https://github.com/oneulddu/Retrine/issues/94)) ([6e610b8](https://github.com/oneulddu/Retrine/commit/6e610b8b0dc0314494e432a7e3511ac6c2f1cdbd))
* Settings backups include audio presets ([9f9c166](https://github.com/oneulddu/Retrine/commit/9f9c166df42938bdf245749d2750d2d63e374568))
* Late song moves are ignored while the queue is hidden ([#87](https://github.com/oneulddu/Retrine/issues/87)) ([6395e5e](https://github.com/oneulddu/Retrine/commit/6395e5e6f0933df7f43932530e1ccc91c932ead3))
* Custom artist logos with a non-destructive logo editor ([b0c8c71](https://github.com/oneulddu/Retrine/commit/b0c8c71bd80827a8ec7f38d9a89f5e61a98a708a))
* Long-press an album cover to choose a motion cover ([fdb8d00](https://github.com/oneulddu/Retrine/commit/fdb8d009d6abe35f31604e95ecc3f966406b883d))
* RyukSign is listed when adding the app source ([febfbe7](https://github.com/oneulddu/Retrine/commit/febfbe715d74428864405ba366e7c5854b1bc6ea))
* Corrected .deb and download wording in the update notice ([3c5ef6b](https://github.com/oneulddu/Retrine/commit/3c5ef6baf3178a34c29617e1ad384f33ebe56024))
* An Add App Source button on the update screen ([9b20dc4](https://github.com/oneulddu/Retrine/commit/9b20dc462e2b860430d447c7524d7504a351d868))
* Per-output left/right balance in audio effects ([67748ff](https://github.com/oneulddu/Retrine/commit/67748ffe1cbc055debf33c57964ad4ca8cee1f69))
* The progress bar no longer cuts off at the start and end of a song ([#96](https://github.com/oneulddu/Retrine/issues/96)) ([c18f148](https://github.com/oneulddu/Retrine/commit/c18f148db599c81664e4d10d52aa866ba23742a9))
* Local motion covers play in the playback bar and lists ([6bb8e73](https://github.com/oneulddu/Retrine/commit/6bb8e7316810a97290285c95db600b483921ef59))
* Edit each tab bar tab's position, visibility, name and icon in one place ([acda6fa](https://github.com/oneulddu/Retrine/commit/acda6fa20c1f3653cc090214151d5ee53e6db0be))
* Long-press the player's lyrics button to open lyrics sources and sync ([3e59829](https://github.com/oneulddu/Retrine/commit/3e598291b45059b50521d5ad069bd65973bc3d47))
* Fixed the player progress bar's end point and non-square cover display ([#94](https://github.com/oneulddu/Retrine/issues/94)) ([aadebe5](https://github.com/oneulddu/Retrine/commit/aadebe5e81bb2a5bc4c97ca16a816b32f0412c29))
* Dragging the player down moves the whole screen ([#95](https://github.com/oneulddu/Retrine/issues/95)) ([54f5319](https://github.com/oneulddu/Retrine/commit/54f5319c158e28d580903531c8cafad184680ddd))

## [1.0.1-beta.9](https://github.com/oneulddu/Retrine/compare/v1.0.1-beta.8...v1.0.1-beta.9) (2026-11-30)


### Fixes

* Nebula 비주얼라이저 강도 조절 추가 ([#88](https://github.com/oneulddu/Retrine/issues/88)) ([20e0d07](https://github.com/oneulddu/Retrine/commit/20e0d07e2db437e89d1c441f2eb5f9622cdf5c02))
* 대기열 곡 이동 후 멈춤 진단 로그 추가 ([#87](https://github.com/oneulddu/Retrine/issues/87)) ([d2d447b](https://github.com/oneulddu/Retrine/commit/d2d447b4d9dcd3f25547a505867bec768c775528))
* 대기열 손잡이를 당겨도 플레이어가 닫히지 않게 ([#87](https://github.com/oneulddu/Retrine/issues/87)) ([768fb7b](https://github.com/oneulddu/Retrine/commit/768fb7b0080cb24fbbb1bba3ca79342a420d84e0))
* 리디자인 유해 콘텐츠 배지 스타일 선택 및 Live Activity E 배지 추가 ([#84](https://github.com/oneulddu/Retrine/issues/84)) ([113ca2e](https://github.com/oneulddu/Retrine/commit/113ca2e91175e2ab96bf81ae2ea5b43d9616b0d8))
* 설정 개편 남은 정리와 WireGuard 설정 검색 추가 ([8c3fae1](https://github.com/oneulddu/Retrine/commit/8c3fae11b051d8e77307eb09f97b4bffc60cb0f6))
* 앱 전환 뒤 모션 커버 유지와 오른쪽 블러 빈틈 수정 ([#89](https://github.com/oneulddu/Retrine/issues/89)) ([2078066](https://github.com/oneulddu/Retrine/commit/207806683be0f5fae2071569d6d6876b58d2e51f))
* 음질 상세 팝오버가 유리 설정을 따르게 ([#89](https://github.com/oneulddu/Retrine/issues/89)) ([74d6a58](https://github.com/oneulddu/Retrine/commit/74d6a581a35177ff39e636564911bd47fc4c64ce))
* 커버 따라가기가 셔플·반복·Connect·대기열 아이콘 색도 반영하게 수정 ([#85](https://github.com/oneulddu/Retrine/issues/85)) ([957ec24](https://github.com/oneulddu/Retrine/commit/957ec2465303020e36397cdcde4ab5d3ef49d729))
* 플레이어 위로 밀어 올린 뒤 첫 탭이 먹히지 않던 문제 ([#89](https://github.com/oneulddu/Retrine/issues/89)) ([446121e](https://github.com/oneulddu/Retrine/commit/446121e5a638840a895148144a50acc1c495ef4f))
* 한국어가 아닌 화면에서 영어 체인지로그 표시 ([4220569](https://github.com/oneulddu/Retrine/commit/422056955ab963d44afa1ef079a98cdf8b26430b))

<!-- en -->
**English**

### Fixes

* Intensity control for the Nebula visualizer ([#88](https://github.com/oneulddu/Retrine/issues/88)) ([20e0d07](https://github.com/oneulddu/Retrine/commit/20e0d07e2db437e89d1c441f2eb5f9622cdf5c02))
* Diagnostic logging for the queue stalling after a song is moved ([#87](https://github.com/oneulddu/Retrine/issues/87)) ([d2d447b](https://github.com/oneulddu/Retrine/commit/d2d447b4d9dcd3f25547a505867bec768c775528))
* Dragging a queue handle no longer closes the player ([#87](https://github.com/oneulddu/Retrine/issues/87)) ([768fb7b](https://github.com/oneulddu/Retrine/commit/768fb7b0080cb24fbbb1bba3ca79342a420d84e0))
* A choice of explicit badge style in the redesign, and an E badge in the Live Activity ([#84](https://github.com/oneulddu/Retrine/issues/84)) ([113ca2e](https://github.com/oneulddu/Retrine/commit/113ca2e91175e2ab96bf81ae2ea5b43d9616b0d8))
* The rest of the settings reorganization, and WireGuard settings in search ([8c3fae1](https://github.com/oneulddu/Retrine/commit/8c3fae11b051d8e77307eb09f97b4bffc60cb0f6))
* The motion cover stays after switching apps, and the blur reaches the right edge ([#89](https://github.com/oneulddu/Retrine/issues/89)) ([2078066](https://github.com/oneulddu/Retrine/commit/207806683be0f5fae2071569d6d6876b58d2e51f))
* The audio quality popover follows the glass settings ([#89](https://github.com/oneulddu/Retrine/issues/89)) ([74d6a58](https://github.com/oneulddu/Retrine/commit/74d6a581a35177ff39e636564911bd47fc4c64ce))
* Follow the cover also colors the shuffle, repeat, Connect and queue icons ([#85](https://github.com/oneulddu/Retrine/issues/85)) ([957ec24](https://github.com/oneulddu/Retrine/commit/957ec2465303020e36397cdcde4ab5d3ef49d729))
* The first tap works again after pushing the player up past the top ([#89](https://github.com/oneulddu/Retrine/issues/89)) ([446121e](https://github.com/oneulddu/Retrine/commit/446121e5a638840a895148144a50acc1c495ef4f))
* English release notes on screens in languages other than Korean ([4220569](https://github.com/oneulddu/Retrine/commit/422056955ab963d44afa1ef079a98cdf8b26430b))

## [1.0.1-beta.8](https://github.com/oneulddu/Retrine/compare/v1.0.1-beta.7...v1.0.1-beta.8) (2026-11-28)


### Fixes

* Apple Music 대기열 드래그·iPad 겹침 수정 및 최근 재생 표시 옵션 추가 ([#76](https://github.com/oneulddu/Retrine/issues/76)) ([234be40](https://github.com/oneulddu/Retrine/commit/234be4074ab6aa77255beadcbc9e9a1564960c11))
* 닫기 드래그·재조회·Visualizer 전환 시 플레이어 배경 깜빡임과 사라짐 수정 ([9f31efd](https://github.com/oneulddu/Retrine/commit/9f31efd57eafaeea15100882482b41bc1eabc5ef))
* 모션 아트워크 하단 거울 연장 배율을 높여 뒤집힘 윤곽 제거 ([#82](https://github.com/oneulddu/Retrine/issues/82)) ([28684b4](https://github.com/oneulddu/Retrine/commit/28684b4908fbf00769241252d8a36d351277ae2f))
* 모션 커버 카탈로그의 다중 에디션·트랙 수 매칭 보강 ([8a8e6a4](https://github.com/oneulddu/Retrine/commit/8a8e6a46e7c51dc5b0d849fff1213276615b1c34))
* 밝은 배경 음질 팝오버 유리·재생 바 세로 고정·음량 바 캡슐 잘림 수정 ([2d4daab](https://github.com/oneulddu/Retrine/commit/2d4daabe42e4a77569933882e2bc4a0b01c6147e))
* 비활성·숨김 상태의 Fluid·배경 커버 전처리 보류 ([#79](https://github.com/oneulddu/Retrine/issues/79)) ([2568d9e](https://github.com/oneulddu/Retrine/commit/2568d9e69c7a82570c4342e96baa00e4695c5589))
* 움직임 배경의 클립 없는 노래에 정지·색상·플루이드 선택 추가 ([#80](https://github.com/oneulddu/Retrine/issues/80)) ([a579193](https://github.com/oneulddu/Retrine/commit/a5791934764d46e866d0a44242c246dd9f9f4ddf))
* 음량 바 held rail 배경 갱신과 축소 중 슬라이더 추적 보강 ([c77d23e](https://github.com/oneulddu/Retrine/commit/c77d23edff63eb2b328e6e8bd2f918539a97138f))
* 잠금 화면 가사 글꼴 크기 상향 및 크기 선택 옵션 추가 ([4375244](https://github.com/oneulddu/Retrine/commit/437524412febcf2addaaea89ef60e1fd0125dfc5))
* 잠금 화면 위젯 커버 유지·앱 글꼴 반영·모션 가사 인코딩 개선 ([#81](https://github.com/oneulddu/Retrine/issues/81)) ([899714d](https://github.com/oneulddu/Retrine/commit/899714d7b82b89048010fa2569f56784face1cf7))
* 재설계 음질 상세 팝오버를 밝기 반응형 Clear Liquid Glass로 전환 ([#83](https://github.com/oneulddu/Retrine/issues/83)) ([0b0d0c0](https://github.com/oneulddu/Retrine/commit/0b0d0c08995038fe701355631549a3d954e0f12b))
* 재설계 큐 '최근 재생' 이력 보존과 '계속 재생' 전환 모션 개선 ([6f3c439](https://github.com/oneulddu/Retrine/commit/6f3c4392a61dc1662c02220b9cd242b9bd2932b8))
* 큐 재정렬 거절·닫기 취소 후 그립 소실과 중단 고착 수정 ([fa3e7fb](https://github.com/oneulddu/Retrine/commit/fa3e7fb20295ec3265421394180522ce9399c101))
* 푸터 활성 디스크 초기 정렬과 Encore 아이콘 배경 갱신 중복 렌더 제거 ([bd7e4f0](https://github.com/oneulddu/Retrine/commit/bd7e4f0aa34383b7f64256cef0a03bd3bfed932d))
* 푸터 활성 버튼의 destOut 제거 및 마스크 구멍 전환으로 검정 채움 수정 ([#83](https://github.com/oneulddu/Retrine/issues/83)) ([38e232b](https://github.com/oneulddu/Retrine/commit/38e232b26ff494449f0532c57f960bf1e5417973))
* 플레이어 UI 잉크가 배경 색감과 밝기에 반응하도록 개선 ([#82](https://github.com/oneulddu/Retrine/issues/82)) ([a4a9eb4](https://github.com/oneulddu/Retrine/commit/a4a9eb4eceb0d2c259e3b4f49703dfb2ae22e272))
* 플레이어 닫기 취소·알림 센터 전환 시 모션 커버 유지 ([0329e9a](https://github.com/oneulddu/Retrine/commit/0329e9a8ecd36b18abfda4b5034d04394c89ab60))
* 플루이드 Smooth 배경의 채도 클램프와 하단 음영을 Apple Music 색감에 맞춤 ([#82](https://github.com/oneulddu/Retrine/issues/82)) ([d7cb4a5](https://github.com/oneulddu/Retrine/commit/d7cb4a5a3708c2747807ac8cc1403716a198b22d))


### Performance

* Connect Bonjour 탐색 실패에 지수 백오프 적용 ([0c084d7](https://github.com/oneulddu/Retrine/commit/0c084d72809c3519b21b2b940f2e1c617c0ea784))
* 비활성 중 아트워크·큐·미니플레이어 갱신 보류와 가사 중복 조회 줄이기 ([4facb03](https://github.com/oneulddu/Retrine/commit/4facb03219fdd0a8a9154b34e1341894dc512c50))

## [1.0.1-beta.7](https://github.com/oneulddu/Retrine/compare/v1.0.1-beta.6...v1.0.1-beta.7) (2026-11-27)


### Fixes

* AI DJ를 열 때 빈 대기열의 레이아웃 반복으로 죽던 문제 ([098ddc3](https://github.com/oneulddu/Retrine/commit/098ddc33bb73ebf3172fe08f2b6caaf96095f44d))
* Apple Music 대기열의 손잡이 드래그와 AutoMix 토글 상태 동기화 ([#74](https://github.com/oneulddu/Retrine/issues/74)) ([0370439](https://github.com/oneulddu/Retrine/commit/037043960f51b4e07d1006ffcfd4cde7b418f568))
* Fluid 네모 조각 없애고 클립 없는 곡 배경 멈춤 추가 ([#66](https://github.com/oneulddu/Retrine/issues/66)) ([4d60954](https://github.com/oneulddu/Retrine/commit/4d609543ee3545a422c0a3f1587bd7226c053c52))
* IPA 빌드가 macOS 러너를 못 받으면 Intel 러너로 다시 빌드 ([#69](https://github.com/oneulddu/Retrine/issues/69)) ([f4bf885](https://github.com/oneulddu/Retrine/commit/f4bf8857a1113c50369098823cefaa452b263381))
* iPad을 돌리면 홈 머리 버튼이 아바타를 따라가지 않던 문제 ([66dfc1b](https://github.com/oneulddu/Retrine/commit/66dfc1b0144440433e161a2172f7e004a90e6a68))
* 볼륨을 끄면 커버 아래 틈, DJ 버튼과 가사 머리 겹침 ([#71](https://github.com/oneulddu/Retrine/issues/71)) ([64275d8](https://github.com/oneulddu/Retrine/commit/64275d88308490cb382f70e27926ceb54cb835eb))
* 설정 가져오기에서 파일 선택 뒤 반응이 없던 문제 ([#75](https://github.com/oneulddu/Retrine/issues/75)) ([21dac9f](https://github.com/oneulddu/Retrine/commit/21dac9fcb7b77712ca3640f0e1b092f28280e8e1))
* 설정 검색 기록과 번역 설정의 개편 후속 정리 ([0a98534](https://github.com/oneulddu/Retrine/commit/0a985347d2ee0365ae4eb2a2be9cd71f9e82d315))
* 설정 의존 행·경로 문구·백업 제외 정리 ([1aca697](https://github.com/oneulddu/Retrine/commit/1aca697cefb9296c45290c2abfcb1a2fdd71953c))
* 설정 첫 화면을 목적별 여섯 구역으로 정리 ([9af6032](https://github.com/oneulddu/Retrine/commit/9af6032c9afb18a1b28c4390245170118e3cdd33))
* 설정 페이지 안의 중복과 오배치 정리 ([cb9e731](https://github.com/oneulddu/Retrine/commit/cb9e7319db0c427ee47090796475976e2eabb9e8))
* 움직이는 아트워크 누락·검은 띠 고치고 Smooth 기본 ([#67](https://github.com/oneulddu/Retrine/issues/67)) ([502a8f9](https://github.com/oneulddu/Retrine/commit/502a8f99d9ad03d81ae27545dafefd697bb29801))
* 커스텀 탭 막대가 실행 직후 일부 탭과 아이콘을 놓치던 문제 ([#72](https://github.com/oneulddu/Retrine/issues/72)) ([47ae35c](https://github.com/oneulddu/Retrine/commit/47ae35cba45f47a1a1f9969586d5553f54b4d565))

## [1.0.1-beta.6](https://github.com/oneulddu/Retrine/compare/v1.0.1-beta.5...v1.0.1-beta.6) (2026-11-26)


### Fixes

* iPad 창을 줄일 때 가사 커버가 헤더에 가려지지 않게 ([654271b](https://github.com/oneulddu/Retrine/commit/654271bf554b1c4dedac767f6f3dbd6216e8b9ab))
* iPad 플레이어 패널을 여닫을 때 탭 막대 페이드 경계 없애기 ([#63](https://github.com/oneulddu/Retrine/issues/63)) ([e6d303c](https://github.com/oneulddu/Retrine/commit/e6d303c325047de768ac4c240b86474ba3f2ad7c))
* Pixie 패치가 실행 메모리 밖 패딩을 쓰지 않게 하기 ([a776af5](https://github.com/oneulddu/Retrine/commit/a776af56d4583f75fc8c84940539007d1af702f0))
* 배경 색 읽기마다 진행 막대를 다시 배치하지 않기 ([8f74555](https://github.com/oneulddu/Retrine/commit/8f745551695aeabef37c33c3e71cbe41bf97e902))
* 새 디자인 플레이어·Fluid·가사·재생목록을 Apple Music 방식으로 ([#64](https://github.com/oneulddu/Retrine/issues/64)) ([48f6a0a](https://github.com/oneulddu/Retrine/commit/48f6a0a720722b9c0c360c3eb6644fb37eb3d288))
* 잠금 화면 가사 클립 발열 대응 보완 ([c30cc3d](https://github.com/oneulddu/Retrine/commit/c30cc3de89e16308790df9242445a05170742159))
* 잠금 화면 가사 클립의 불필요한 인코딩 줄이기 ([1a2e1fd](https://github.com/oneulddu/Retrine/commit/1a2e1fd73d19b495710a699eb82653837b05d992))
* 잠금 화면 카드 부모 앱은 서명 불일치 때만 지정 ([586e50d](https://github.com/oneulddu/Retrine/commit/586e50d05944a4a8917673f7882604f50879d35d))
* 재생 중 불필요한 백그라운드 작업 줄이기 ([1aa0336](https://github.com/oneulddu/Retrine/commit/1aa0336d91453655113a1f8f5f2a4a0e1f3fbdbd))
* 재서명한 앱에서 잠금 화면 카드를 누르면 Spotify가 열리게 하기 ([#65](https://github.com/oneulddu/Retrine/issues/65)) ([9099eae](https://github.com/oneulddu/Retrine/commit/9099eae87e121abf83b3e4fa6cf5b93bf3b0e14a))


### Performance

* 가려지거나 사라진 가사·배경·진행 막대 갱신 멈추기 ([b430906](https://github.com/oneulddu/Retrine/commit/b43090674fd4ec2387b3f2839a57e43ec99ca0c7))

## [1.0.1-beta.5](https://github.com/oneulddu/Retrine/compare/v1.0.1-beta.4...v1.0.1-beta.5) (2026-11-25)


### Fixes

* Pixie 삭제 실패 안내를 개수와 이유로 요약 ([ac8f44e](https://github.com/oneulddu/Retrine/commit/ac8f44e21a1461a1a754a718dd2cdceab83bd4db))
* Pixie로 받은 곡의 가사를 오프라인용으로 저장 ([967aec7](https://github.com/oneulddu/Retrine/commit/967aec7dc65b812e802f6cfff4fc61cd90a7dde2))
* Spotify 9.2.2를 Pixie 없이 지원 ([d7d70e2](https://github.com/oneulddu/Retrine/commit/d7d70e25a10e6020e21b2f552556dd803c700398))
* Spotify 9.2.2에서도 Pixie 다운로드 허용 ([5b07970](https://github.com/oneulddu/Retrine/commit/5b07970c0737d563507e17e5cfd5be89993b3091))
* Spotify 9.2.2에서도 크레딧 카드 숨기기 ([407e067](https://github.com/oneulddu/Retrine/commit/407e0677db1beeea76fa5d6d681dc502cc353c10))
* 가사 삭제 직후 다시 켜기와 재생 저장 공간 확보 보완 ([f2a642a](https://github.com/oneulddu/Retrine/commit/f2a642a896fcbda74406d28fac26c001de4daf39))
* 사용이 꺼진 Pixie 대상은 어떤 빌드에도 넘기지 않기 ([bc228b6](https://github.com/oneulddu/Retrine/commit/bc228b6b90d50acc7a42bb00f47ed79e75a4da27))
* 좁은 행의 둥근 재생 버튼과 미니 플레이어 영상 마스크 ([e250b11](https://github.com/oneulddu/Retrine/commit/e250b11cbacaba0d3b24a6ff2ba52988affff5ca))
* 카드를 모두 숨긴 플레이어 아래 빈 스크롤 없애기 ([d949236](https://github.com/oneulddu/Retrine/commit/d9492360e84fe7fca2c8f045316a1df8b14643ca))
* 플레이어 카드 머리글 숨기기와 Messages 링크 정리 ([bc6f172](https://github.com/oneulddu/Retrine/commit/bc6f1723baed4988185c0a7cde4c28c89492f494))
* 플레이어 하네스에 Pixie 가사 큐 대역 추가 ([4cf44ff](https://github.com/oneulddu/Retrine/commit/4cf44ff99b74e0e1cea7f03e76c829b31c067990))

## [1.0.1-beta.4](https://github.com/oneulddu/Retrine/compare/v1.0.1-beta.3...v1.0.1-beta.4) (2026-11-25)


### Fixes

* RTL에서 모드 설정 색상 견본 행 순서 수정 ([6c2910b](https://github.com/oneulddu/Retrine/commit/6c2910bb62a5311494b09bf15cf0e1df84233d73))
* 개발 빌드의 폰 드라이버 토큰을 키체인에 저장 ([96d42c8](https://github.com/oneulddu/Retrine/commit/96d42c8e1f7e0b1c0ed91146da8780b45ad51668))
* 발열 무시를 켠 Visualizer 대체 화면이 과열 때 사라지지 않게 ([d14c165](https://github.com/oneulddu/Retrine/commit/d14c16574ff577aca00f311945957e10805f7e00))
* 작은 보관함 헤더와 목록이 위로 밀려 올라가지 않게 ([015fe2a](https://github.com/oneulddu/Retrine/commit/015fe2ac87fd55c5284bb252ac192a1442b2992e))


### Performance

* Live Activity가 가사 조회 완료 기록을 따로 쌓지 않기 ([e38010c](https://github.com/oneulddu/Retrine/commit/e38010c20d215f3d71608fce02dd39d1b000ffc8))
* Visualizer가 그리는 빈도만큼만 화면 주사율 요청 ([3f89dc2](https://github.com/oneulddu/Retrine/commit/3f89dc2a2d3bd41689d34e5fd3e01f82216ead41))
* WireGuard 이미지 변경 때 준비 재검증을 하나로 합치기 ([4c3a186](https://github.com/oneulddu/Retrine/commit/4c3a18662fba3a42a736fbf5456f272873ce7eef))
* 화면 밖 앨범·아티스트 영상 헤더의 디코더 해제 ([10be11f](https://github.com/oneulddu/Retrine/commit/10be11f70a2253f637697cb4ab9ea4a2c7a26e4b))

## [1.0.1-beta.3](https://github.com/oneulddu/Retrine/compare/v1.0.1-beta.2...v1.0.1-beta.3) (2026-11-25)


### Fixes

* Pixie 화면 이동 충돌을 막고 지원 로그에서 기기 정보 빼기 ([182bb5d](https://github.com/oneulddu/Retrine/commit/182bb5d4e3e82d1c9e910011ebcc06c47d65584f))
* RTL 언어와 큰 글자 크기에서 설정·Sing·Recap·투어 배치 수정 ([8a7b1e5](https://github.com/oneulddu/Retrine/commit/8a7b1e592d67343d6fda070f78882432e15f2c37))
* Spotify 파일 이동에도 비공개 클래스를 찾고 9.2.0 로컬 재생 허용 ([a5dd8ab](https://github.com/oneulddu/Retrine/commit/a5dd8ab16307f97e648993acbc9e043cbe8625b0))
* 릴리스에서 진단 서버를 빼고 링크·로그·입력 검사 보강 ([22fb020](https://github.com/oneulddu/Retrine/commit/22fb020be76793ca9d3bd92e028998ed7d8f381f))
* 프로필 드로어에서 모드 설정 행이 사라지던 문제 수정 ([3e4c2b5](https://github.com/oneulddu/Retrine/commit/3e4c2b51ae0d667b06b03a9065ee4dfd8d0765d2))


### Performance

* Smooth 배경·가사 화면·이미지 렌더의 메모리 줄이기 ([f573dae](https://github.com/oneulddu/Retrine/commit/f573daec4e5abbce0838e9b1bc4e5e5792160544))
* 꺼진 기능의 시작 작업을 미루고 시작 안정성 보강 ([9ca8c94](https://github.com/oneulddu/Retrine/commit/9ca8c94185db14ea43799b367c2436bfcc270011))
* 누수와 무제한 캐시를 정리하고 번역 첫 읽기 대기 줄이기 ([ec83db9](https://github.com/oneulddu/Retrine/commit/ec83db954f86898ca0ba0d5adc4d697cc21e2c5e))

## [1.0.1-beta.2](https://github.com/oneulddu/Retrine/compare/v1.0.1-beta.1...v1.0.1-beta.2) (2026-11-24)


### Features

* Spotify 9.1.78·9.1.88 지원 종료 ([aa4ccdf](https://github.com/oneulddu/Retrine/commit/aa4ccdffff33c0d3e288b9001d2bac2bddf7a176))


### Fixes

* Spotify 내부 구조가 바뀌어도 충돌하지 않게 보호 ([42d7665](https://github.com/oneulddu/Retrine/commit/42d7665bf31a892468cd58ceccafb48c43f6ecc2))
* 라이트 모드에서 Retrine 알림과 시트가 밝게 뜨는 문제 수정 ([4073088](https://github.com/oneulddu/Retrine/commit/40730888c74a02e6031a52b4bacf8b6f61611644))
* 보안·개인정보 감사 P0 항목 수정 ([8f0129a](https://github.com/oneulddu/Retrine/commit/8f0129ade93a86e5a5f3c66da26f024c92861cc5))
* 재생 화면 제스처와 속도 표시의 해제된 참조 제거 ([bc959f6](https://github.com/oneulddu/Retrine/commit/bc959f6709b90179741fb01cfb3ff17b2bc6fc98))
* 진단 내보내기의 로그 접두사 범위 오류 수정 ([4eb6ca2](https://github.com/oneulddu/Retrine/commit/4eb6ca23e61131318f13d2cb99e700f7631254f7))


### Performance

* Sing의 CPU·ANE 모델 동시 상주 줄이기 ([929e2b3](https://github.com/oneulddu/Retrine/commit/929e2b3204a9983249faa30e392455860f121abd))
* WireGuard를 끄면 Go 런타임을 불러오지 않기 ([860724f](https://github.com/oneulddu/Retrine/commit/860724f65e3e99bd6d5b102aa7a8f0d366b68f78))
* 감상기록을 메모리에 다 올리지 않고 필요할 때 읽기 ([d11b307](https://github.com/oneulddu/Retrine/commit/d11b3078072d514f7576717253e2b3f555263c2a))
* 아티스트 블러·유체 배경·가사 화면의 GPU 메모리 줄이기 ([00e20ee](https://github.com/oneulddu/Retrine/commit/00e20ee7c2287149877e6e7b0bdaa726cae742b6))
* 잠금화면 미리보기 메모리 경고 대응과 시작 시 검색 줄이기 ([4dc6333](https://github.com/oneulddu/Retrine/commit/4dc633303fe93653ccc1333de18bfbe9ebe9c92c))
* 컨볼버 IR 로드와 무손실 엔진 버퍼 메모리 줄이기 ([2680c8f](https://github.com/oneulddu/Retrine/commit/2680c8fe45d786eb64c7b8375de55a86666504a4))


### Chores

* 다음 베타 버전을 1.0.1-beta.2로 고정 ([34b08a5](https://github.com/oneulddu/Retrine/commit/34b08a56a107b489206d21da9e7e6e4f955d8a88))

## [1.0.1-beta.1](https://github.com/oneulddu/Retrine/compare/v1.0.1-beta.0...v1.0.1-beta.1) (2026-11-24)


### Fixes

* WireGuard 유휴 연결 절단과 리스너 복구 회귀 수정 ([c4fa499](https://github.com/oneulddu/Retrine/commit/c4fa49985c63877628963bb564df00c420b59c70))
* 모션 위 가사 클립 교체와 할당 실패 처리 수정 ([b32ee6f](https://github.com/oneulddu/Retrine/commit/b32ee6f91163b2b426656843f2cfe55e81e9c3fc))
* 새 디자인 레이어 훅 스레드 가드와 비활성 Fluid 배경 수정 ([1e0b6ee](https://github.com/oneulddu/Retrine/commit/1e0b6eea4214db5f1342a74d2d218b401135778d))
* 폰트 가져오기·번역 저장소 잠금 해제 순서·정리 용량 표시 수정 ([b210914](https://github.com/oneulddu/Retrine/commit/b2109142418827c8a9d574844d34496ed73cfc52))


### Performance

* Smooth 셰이더가 전환 뒤 다음 그림만 읽게 하기 ([130493c](https://github.com/oneulddu/Retrine/commit/130493c67b25c661ecd26362239fee3dde72f816))
* WireGuard 준비 후 복구 타이머·직접 가사 세션·바이트 집계 줄이기 ([f906985](https://github.com/oneulddu/Retrine/commit/f9069859d2126228ad9f92b5ed6318cdf4be772c))
* 가사 조회·저장과 잠금화면·Live Activity·가사 화면 유휴 작업 줄이기 ([af4ac9e](https://github.com/oneulddu/Retrine/commit/af4ac9e793a06b878477fd9301f09b2dfeb9f468))
* 새 디자인 탭바·색 훅·금요일 링·다운로드 버튼 반복 작업 줄이기 ([f39299e](https://github.com/oneulddu/Retrine/commit/f39299eeac2e6c4d65188b3852daec0e40509170))
* 오디오 기능의 유휴 깨우기 줄이기 ([c560878](https://github.com/oneulddu/Retrine/commit/c560878f9549a5d61fe01e072ffe89c0b1c78d48))
* 잠금화면 배경·모션 클립·PiP·수면 타이머 반복 작업 줄이기 ([f1a4c25](https://github.com/oneulddu/Retrine/commit/f1a4c25ec033807fa5b64cfe482e5c2d5d549708))
* 카운터 저장·AutoMix·언어 인식기의 반복 비용 줄이기 ([3d6f4f2](https://github.com/oneulddu/Retrine/commit/3d6f4f2c4f5114c0b0b4d85b8788a2e5ccb54d5f))

## [1.0.1-beta.0](https://github.com/oneulddu/Retrine/compare/v1.0.0...v1.0.1-beta.0) (2026-11-24)


### Features

* 모든 곡 가사 가져오기와 로컬 파일 내장 가사 지원 ([a1bf798](https://github.com/oneulddu/Retrine/commit/a1bf798d9aa1264cccb1f11502c390edc2ea66af))
* 새 디자인 유리 재질·색조·터치 반응과 저장 표시 선택 추가 ([90fc689](https://github.com/oneulddu/Retrine/commit/90fc68905d7e59ba043c6b2acdb60de1b50a5ea6))
* 아티스트 Play를 길게 눌러 셔플 재생 ([9d2ebcf](https://github.com/oneulddu/Retrine/commit/9d2ebcf6be8085d84cb3db6726a5982672378c50))
* 앨범 트랙 번호를 디스크별로 표시 ([89b9c0c](https://github.com/oneulddu/Retrine/commit/89b9c0cac4e4db112a17567c7af1f0a514e11b4d))
* 플레이리스트 헤더 정보 표시 스위치 추가 ([f63e16c](https://github.com/oneulddu/Retrine/commit/f63e16c041ed78fd0bfd2ec1be25be5fb57da4c5))


### Fixes

* TTML 크기 제한·모션 임시 파일 정리·잠금화면 반복 비용 수정 ([1a57904](https://github.com/oneulddu/Retrine/commit/1a579042658d18ccb402b238fee3cc64cb3114bb))
* WireGuard 시작 실패 복구와 연결·다이얼 시간 제한 수정 ([cd8c0eb](https://github.com/oneulddu/Retrine/commit/cd8c0ebb8e439fbbf65d62a8f605dcbfd5996087))
* 레이어 훅·Connect·머리 제스처·폰트의 스레드 경쟁 수정 ([4d47d63](https://github.com/oneulddu/Retrine/commit/4d47d631e7191d78044128616f313e17d20eb0b6))
* 백업에서 WireGuard 설정 제외와 확장·SponsorBlock 메모리 안정성 수정 ([3d91c93](https://github.com/oneulddu/Retrine/commit/3d91c93487e1844948e9a0bea459a29c8dd10d03))
* 번역 저장소·WireGuard 리스너·광고 차단 재생·빌드 스크립트 안정성 수정 ([0bc46ef](https://github.com/oneulddu/Retrine/commit/0bc46ef9f4516157d0eed1edb848a61053c103fa))
* 새 디자인 숨은 플레이어 GPU 작업·유리·앨범 노트 수정 ([0493378](https://github.com/oneulddu/Retrine/commit/0493378e257382bb841e2eedf02040df860a2fd3))
* 새 디자인 저장 표시·가사 카드·가사 버튼 유리 안정성 수정 ([1c20299](https://github.com/oneulddu/Retrine/commit/1c202995b9fbbb47efb22806d3c10fa3996e6598))
* 설정·진단·공용 유틸의 감사 지적 수정 ([ce4c44a](https://github.com/oneulddu/Retrine/commit/ce4c44a9ae215d77a88aa40329b00f7abc17e227))
* 시작 정리가 실패하면 가져오기 임시 폴더 정리를 다시 시도 ([5ad1a8d](https://github.com/oneulddu/Retrine/commit/5ad1a8dfbbe12c68292baccf39526fda21d95706))
* 아티스트 월별 리스너를 정보 섹션 설정에서 첫 화면부터 숨김 ([0c24b60](https://github.com/oneulddu/Retrine/commit/0c24b608caed977949fc2071c697a99d9f9ded3d))
* 오디오 렌더링 경로의 버퍼 넘침·레이스·재귀 깊이 수정 ([e5b89a0](https://github.com/oneulddu/Retrine/commit/e5b89a0a272c472fa3f75c662d7f1aeaffb4bcc9))
* 지역 spclient 서버를 쓰는 계정에서도 요청 헤더 수집 ([79e5de2](https://github.com/oneulddu/Retrine/commit/79e5de226c4264f9a0c48181207a708f65b44339))
* 키 없는 가사 소스가 오프라인 저장을 막던 문제와 잠금화면 가사 안정성 수정 ([af3e2f2](https://github.com/oneulddu/Retrine/commit/af3e2f28b36222e38692a02141890357d366acc2))


### Performance

* 가사 배경·설정 화면·가사 줄 배치의 반복 비용 줄임 ([9c089df](https://github.com/oneulddu/Retrine/commit/9c089df16fe3aba17dfceaa18fde9c451121184b))
* 광고 차단 네트워크 훅의 청크별 경로 검사와 응답별 할당 제거 ([e00763e](https://github.com/oneulddu/Retrine/commit/e00763e050c333bb0581989946af38fe48aaf81f))


### Chores

* 다음 베타를 1.0.1로 지정 ([7667374](https://github.com/oneulddu/Retrine/commit/7667374b1b314ccb6720193983cfa563ffdfb082))

## [1.0.0](https://github.com/oneulddu/Retrine/compare/v1.0.0-beta.42...v1.0.0) (2026-11-23)


### Chores

* 1.0.0 정식 출시 ([76145ff](https://github.com/oneulddu/Retrine/commit/76145ffda12ec73fa29f07007aade03166c77980))

## [1.0.0-beta.42](https://github.com/oneulddu/Retrine/compare/v1.0.0-beta.41...v1.0.0-beta.42) (2026-11-23)


### Features

* SponsorBlock 종류별 동작·구간 표시·정시 건너뛰기 ([9a4d2db](https://github.com/oneulddu/Retrine/commit/9a4d2dba08f2e417d9d448192e5130ef9dc35fdb))
* 아티스트 페이지 이름을 가운데 정렬 ([e70abd0](https://github.com/oneulddu/Retrine/commit/e70abd0fc48aa5773d7a40d36b51b9a8652948be))
* 캐시 자동 정리(Spotify 캐시 한도·커버 클립 300MB) ([ac5b1fe](https://github.com/oneulddu/Retrine/commit/ac5b1fe8d77764d1e459fe50dcc4530b690681ad))


### Fixes

* Agent 입력 막대가 있어도 가사·대기열 버튼을 제 줄에 ([20e763f](https://github.com/oneulddu/Retrine/commit/20e763f5bf35d869c122103f801a48f0ee053efd))

## [1.0.0-beta.41](https://github.com/oneulddu/Retrine/compare/v1.0.0-beta.40...v1.0.0-beta.41) (2026-11-22)


### Features

* LiveContainer에서도 Pixie 다운로드·내보내기 사용 ([60cb38e](https://github.com/oneulddu/Retrine/commit/60cb38e877018c5297209584fc2f94b416b12089))


### Fixes

* Apple Music이 ' - Single'을 붙인 싱글의 움직이는 커버 찾기 ([0c2612e](https://github.com/oneulddu/Retrine/commit/0c2612e761e249fba829cd9ebe63eed9d82a0b77))
* 관성 스크롤 중 탭 페이지로 옮겨진 목록도 탭 막대를 줄임 ([ac5f9fb](https://github.com/oneulddu/Retrine/commit/ac5f9fbe2eead3f549114e41c465b2254218b40c))
* 별 모양 추가 버튼을 켜면 설정 미리보기에도 별 표시 ([d91e94d](https://github.com/oneulddu/Retrine/commit/d91e94da8e89c7e54251e8a494cf1c5a2dc7f799))
* 앨범 화면 곡 줄이 안 맞아도 움직이는 커버를 식별 코드로 찾기 ([fa7b57f](https://github.com/oneulddu/Retrine/commit/fa7b57f1e8e5d2cf55250be810bb4d7d5f20b8d0))
* 앨범 화면에서 곡을 눌러도 내보내기가 대기 중에 멈추지 않게 ([9754792](https://github.com/oneulddu/Retrine/commit/9754792884547ac07efc45ba7352b8ab7b79fe6f))
* 재연결된 트랙도 Pixie로 내보내기 ([be7bfda](https://github.com/oneulddu/Retrine/commit/be7bfda394232f31eeef8ff6bb97d8f19c4bbf6d))

## [1.0.0-beta.40](https://github.com/oneulddu/Retrine/compare/v1.0.0-beta.39...v1.0.0-beta.40) (2026-11-22)


### Fixes

* LiveContainer에서 Pixie가 재생을 막던 문제 ([f2ed4b5](https://github.com/oneulddu/Retrine/commit/f2ed4b5f44bff4943551a11bd9f7be0db23348b1))

## [1.0.0-beta.39](https://github.com/oneulddu/Retrine/compare/v1.0.0-beta.38...v1.0.0-beta.39) (2026-11-22)


### Fixes

* Apple Music이 ' - EP'를 붙인 앨범의 움직이는 커버 찾기 ([664b56c](https://github.com/oneulddu/Retrine/commit/664b56c70c8639f3a0b58651c04b0337217d0802))
* iPad 재설계 화면에서 상단 ⋯ 버튼을 뒤로가기와 같은 높이로 ([5d94f86](https://github.com/oneulddu/Retrine/commit/5d94f86e441a66fbb6e356a3b178c6934da48a4c))
* Spotify 9.2.0에서 Pixie 오디오 내보내기 복호화 키 캡처 복구 ([6748d16](https://github.com/oneulddu/Retrine/commit/6748d162ab65298492272373f6682295cdf6408e))
* 가사 스타일 설정에서 프리셋이 한 박자 늦게 들어오던 문제 ([61be643](https://github.com/oneulddu/Retrine/commit/61be6430849e96b41125c1e25199cb83483511cb))
* 라이브러리에 없는 앨범도 Pixie로 다운로드되게 ([2d6cb80](https://github.com/oneulddu/Retrine/commit/2d6cb8048551bee3a26c876a9a456139e3216e06))
* 별 모양 추가 버튼을 켜면 제목 옆에 별 표시 ([a7c1fae](https://github.com/oneulddu/Retrine/commit/a7c1faeb4ab3f88b28b014a9514d00ee9c2562b7))
* 앨범 곡 줄에서 재생 횟수가 좋아요 표시와 겹치던 문제 ([8dc539e](https://github.com/oneulddu/Retrine/commit/8dc539ed0c87ef12cba1486f0d569cadcc2937aa))
* 탭 막대 펼칠 때 검색 원이 줄 위로 떠서 튀던 문제 ([c0f930b](https://github.com/oneulddu/Retrine/commit/c0f930b0ce38e11408c46a5af26fc9bae70c2740))

## [1.0.0-beta.38](https://github.com/oneulddu/Retrine/compare/v1.0.0-beta.37...v1.0.0-beta.38) (2026-11-22)


### Features

* 가사 화면 120Hz를 끌 수 있는 옵션 추가 ([247dbeb](https://github.com/oneulddu/Retrine/commit/247dbeb779f2fc21e30f44e248e8a0ee9f281d6e))
* 움직이는 커버 아래 색과 상단 띠를 Music 앱에 가깝게 ([86d2aac](https://github.com/oneulddu/Retrine/commit/86d2aacdfb1e877877595e50768a0c85c4a80f35))


### Fixes

* iPad 탭 막대 아래 검은 띠와 잘린 탭 이름 수정 ([8384c0c](https://github.com/oneulddu/Retrine/commit/8384c0c37505bab782f18e30c1fe3addae11fa95))
* Premium 재생목록의 칩 줄이 곡 제목 위에 겹치던 문제 수정 ([6330524](https://github.com/oneulddu/Retrine/commit/63305246f2e3da47ae9f11b183fa5b7cdfe8931c))
* 가사 미리보기 탭이 커버 뷰어를 열던 문제 수정 ([b1fbf7a](https://github.com/oneulddu/Retrine/commit/b1fbf7a319a7cfbc09551741b42df4428720840f))
* 가사 화면의 번역·탭·여백 결함 수정 ([c5a523f](https://github.com/oneulddu/Retrine/commit/c5a523f38da910a13978b78d701ee9a1aadcb0d7))
* 대기열 커버·제목 설정·앨범 커버의 갱신 누락 수정 ([9e4998e](https://github.com/oneulddu/Retrine/commit/9e4998e114fa520d5c3f63f2b1378424559136ce))
* 앨범 카드 커버가 다운로드·더보기 캡슐에 가려지던 문제 수정 ([06a5d51](https://github.com/oneulddu/Retrine/commit/06a5d51271f68eadfaabe11dec97f6412d921623))
* 앨범·재생목록·검색·라이브러리 페이지 배치 결함 수정 ([7d4ff68](https://github.com/oneulddu/Retrine/commit/7d4ff685224f214d10927e61e23a8333baa1665b))
* 이름이 다르게 적힌 같은 음반의 움직이는 커버 찾기 ([a20f7cc](https://github.com/oneulddu/Retrine/commit/a20f7cc1a598863bfc25a97032f3addef7f311de))
* 접힌 라이브러리 헤더가 safe area 변경을 따라가게 ([de1452c](https://github.com/oneulddu/Retrine/commit/de1452cd8fd2631aee0c4be351d8401870e2d049))
* 탭 막대·미니 플레이어·고정 메뉴 결함 수정 ([12ae018](https://github.com/oneulddu/Retrine/commit/12ae018561e3b4f5a148ff7a7cd4ea141e9082ce))
* 탭 막대를 펼칠 때 검색 원이 막대 위에 떠 보이던 문제 수정 ([7fb2428](https://github.com/oneulddu/Retrine/commit/7fb2428f2f462d997366e99c515fcc82c59c1cb7))
* 팟캐스트 로딩 띠가 재생 바 위로 뜨던 문제 수정 ([0d50b65](https://github.com/oneulddu/Retrine/commit/0d50b65ba503e50f55a09fa2b27ce77512285cf2))
* 플레이어 가사 미리보기와 제목 줄이 24pt에 남던 문제 수정 ([4a50168](https://github.com/oneulddu/Retrine/commit/4a50168042fbb3db88bb448b70542aec5d8574fa))
* 플레이어 제목 줄이 여백 밖이나 안쪽으로 어긋나던 문제 수정 ([966b973](https://github.com/oneulddu/Retrine/commit/966b9731e7b7d74f63e63c5402291d29e092001a))
* 플레이어의 가사·대기열 전환에서 남던 어긋남 수정 ([646b8c0](https://github.com/oneulddu/Retrine/commit/646b8c033ecce379e7788053592bbdf464370cf6))
* 한국어 앨범 섹션 제목도 스위치로 숨김 ([befb87e](https://github.com/oneulddu/Retrine/commit/befb87e057d56b2e5c12dfd6a803a5012b64c344))
* 한국어 콘서트 섹션도 앨범 스위치로 숨김 ([1ee9347](https://github.com/oneulddu/Retrine/commit/1ee934788aed6e606c17968e6d21932c8d250ac6))


### Performance

* 기기가 뜨거울 때 장식 모션을 멈춤 ([c6431e8](https://github.com/oneulddu/Retrine/commit/c6431e88989d36b4029f3a288930e8923560d6ce))
* 보이지 않는 Spotify 진행 타이머를 멈추고 호출당 낭비를 정리 ([12b6a0f](https://github.com/oneulddu/Retrine/commit/12b6a0f6d3eeb230b22c22393f89239fc7246fbb))
* 플레이어 색 배경의 GPU 사용을 절반 아래로 줄임 ([571ec87](https://github.com/oneulddu/Retrine/commit/571ec8723f979a9b43826342ea8a9a3a00342b00))
* 화면이 안 바뀌는 동안의 갱신과 타이머를 줄임 ([db12c4d](https://github.com/oneulddu/Retrine/commit/db12c4d5d61cb9cfbb4cd91cb827f724a0395485))

## [1.0.0-beta.37](https://github.com/oneulddu/Retrine/compare/v1.0.0-beta.36...v1.0.0-beta.37) (2026-11-21)


### Features

* IPA 빌드 워크플로의 기본 번들 ID를 app.retrine.player로 변경 ([a032e84](https://github.com/oneulddu/Retrine/commit/a032e84081c12886829de1e3c02088dc4cd8bf9c))
* Pixie를 빌드 기본값으로 포함 ([3756c61](https://github.com/oneulddu/Retrine/commit/3756c61e60ca5dafc1b25be47fe6dbedd6e93a23))
* 탭 막대가 줄어들면 검색을 미니 플레이어 오른쪽 원에 표시 ([17039e2](https://github.com/oneulddu/Retrine/commit/17039e260fd668664b322f368d3ea93585557d0e))


### Fixes

* 곡 제목 간단히·번역을 미니 플레이어에도 적용 ([f8f1d35](https://github.com/oneulddu/Retrine/commit/f8f1d35708006e93b602ea29f8570cd0169168c8))
* 곡을 넘길 때 플레이어 커버·제목 줄·음량 바가 어긋나던 문제 수정 ([06d3ac9](https://github.com/oneulddu/Retrine/commit/06d3ac9236e89c99608f5e38af29779d590a83fe))
* 컴필레이션·사운드트랙의 Apple Music 움직이는 커버 찾기 ([03a393b](https://github.com/oneulddu/Retrine/commit/03a393b6fded2d64446b7d16881558a22bca00d6))
* 탭 막대를 펼칠 때 검색 아이콘이 유리에 덮여 흐려지던 문제 수정 ([a4d9292](https://github.com/oneulddu/Retrine/commit/a4d929240d647495314a84f45b5b2933c0227ec8))

## [1.0.0-beta.36](https://github.com/oneulddu/Retrine/compare/v1.0.0-beta.35...v1.0.0-beta.36) (2026-11-20)


### Features

* 가사 한 줄 기본 크기를 키우고 플레이어 설정에 크기 항목 추가 ([9af3c5e](https://github.com/oneulddu/Retrine/commit/9af3c5ebd8002718e9bd7fb33b6d0c9b556e6178))
* 가사 한 줄을 Spotify 가사 미리보기와 같은 모양으로 표시 ([c91abae](https://github.com/oneulddu/Retrine/commit/c91abae4436f9d289f741fc7692ba5d18f0be154))
* 가사 한 줄을 제목 위 컴팩트 배치로 바꾸고 커버를 키움 ([99479d1](https://github.com/oneulddu/Retrine/commit/99479d1204a5c96f397a16dab927ff29dbc2cfd1))
* 새 디자인에서 비디오로 전환 칩을 기본으로 숨김 ([d322721](https://github.com/oneulddu/Retrine/commit/d32272159994ce3c56e6f32d060337e179d91657))


### Fixes

* 가사 한 줄이 비디오로 전환 칩과 겹치지 않게 배치 ([d322721](https://github.com/oneulddu/Retrine/commit/d32272159994ce3c56e6f32d060337e179d91657))
* 비디오로 전환 칩이 떠도 가사 한 줄 표시 ([4da0ff8](https://github.com/oneulddu/Retrine/commit/4da0ff86d172f7eaeefe9fb2bc1b36804cce9d52))
* 업데이트 화면이 이전 버전 내용을 현재 빌드 것으로 보이던 문제 수정 ([1c6838f](https://github.com/oneulddu/Retrine/commit/1c6838f03854fd1d33b62b10d6e1b4fc795b2ab9)), closes [#26](https://github.com/oneulddu/Retrine/issues/26)
* 영상 커버에서 가사 한 줄을 제목 위에 표시 ([858419a](https://github.com/oneulddu/Retrine/commit/858419affccd145c1f154d3157283dfa49af5331))
* 재생 막대를 누를 때 렌즈 모양으로 그려지던 문제 수정 ([cdb6942](https://github.com/oneulddu/Retrine/commit/cdb6942139269a993885e3014f0089117f4090ed)), closes [#30](https://github.com/oneulddu/Retrine/issues/30)
* 재질로 그려진 비디오로 전환 칩을 가사 한 줄이 인식 ([5e6623e](https://github.com/oneulddu/Retrine/commit/5e6623e36a940589be68ead487011f6188febba9))

## [1.0.0-beta.35](https://github.com/oneulddu/Retrine/compare/v1.0.0-beta.34...v1.0.0-beta.35) (2026-11-20)


### Features

* 프로젝트 이름을 Retrine으로 바꾸기 ([397cf8d](https://github.com/oneulddu/Retrine/commit/397cf8dae077e0b78379a9ad1cb95566694bcae9))


### Fixes

* iPad 가로 플레이리스트 헤더 겹침 수정 ([00d61f6](https://github.com/oneulddu/Retrine/commit/00d61f636998986c6a19aab03138134eb5103cb8))
* iPad 가로 플레이어에서 음질 표시 유지 ([f7ade11](https://github.com/oneulddu/Retrine/commit/f7ade119041f276853c6e393958a703aa9a9e430))
* iPad 회전 후 홈 상단 버튼과 배경색이 어긋나는 문제 수정 ([aba6f33](https://github.com/oneulddu/Retrine/commit/aba6f33b959872b752e418ab806e2070a6229aa4)), closes [#28](https://github.com/oneulddu/Retrine/issues/28) [#24](https://github.com/oneulddu/Retrine/issues/24)
* iPad에서 플레이어 ⋯ 메뉴가 로드 중에 멈추는 문제 수정 ([9e3fb8d](https://github.com/oneulddu/Retrine/commit/9e3fb8dea033ddcae593005b4d63ac44a82d70a8)), closes [#28](https://github.com/oneulddu/Retrine/issues/28)
* Pixie 진단 알림이 메인 스레드를 기다리지 않게 ([a4c11da](https://github.com/oneulddu/Retrine/commit/a4c11dafa408c5bcad25eaf66e37b1ced33c90e1))
* Spotify 9.2에서 Premium 흉내를 계정 상태에 적용 ([d013606](https://github.com/oneulddu/Retrine/commit/d013606b1e49ae9ca7e35bb4143ceed1bb0d0d1f))
* 에피소드를 띄운 뒤 플레이어 하단 버튼이 안 눌리는 문제 수정 ([ab65b61](https://github.com/oneulddu/Retrine/commit/ab65b61286d2b05fab3a71328dd2a158bff68f3d))
* 투어가 재시작으로 끝나도 번들 ID 안내 띄우기 ([1400b41](https://github.com/oneulddu/Retrine/commit/1400b41cd23480e99f09c3c318a6a4157c4f1732))
* 팟캐스트 플레이어의 건너뛰기 겹침과 배속 표시 수정 ([3836a98](https://github.com/oneulddu/Retrine/commit/3836a983a606588f670fea8bc57af0e5431e373c)), closes [#28](https://github.com/oneulddu/Retrine/issues/28)
* 플레이어 ⋯ 메뉴의 중복 항목 정리 ([5e74305](https://github.com/oneulddu/Retrine/commit/5e74305dc7801fe3c3062f4892c2f0a6d1ac8177)), closes [#27](https://github.com/oneulddu/Retrine/issues/27)
* 플레이어 닫기 손잡이를 안전 영역 아래에 고정 ([3b34d5e](https://github.com/oneulddu/Retrine/commit/3b34d5e60a0f94cf5571ae1b88c5d52e061a80d6))
* 플레이어 음질 배지와 커버를 Apple Music 배치에 맞춤 ([c04affb](https://github.com/oneulddu/Retrine/commit/c04affbfaa44c2583b8372a53624069af7d83267)), closes [#27](https://github.com/oneulddu/Retrine/issues/27)
* 플레이어 제목 줄의 19 표시와 긴 제목 폭 조정 ([40f7da5](https://github.com/oneulddu/Retrine/commit/40f7da5352fee390a0faf40105a5625b77abb0d9)), closes [#27](https://github.com/oneulddu/Retrine/issues/27)

## [1.0.0-beta.34](https://github.com/oneulddu/Retrine/compare/v1.0.0-beta.33...v1.0.0-beta.34) (2026-11-19)


### Features

* 9.2.0 계정 속성 응답에 Pixie 오프라인 값 적용 ([b20edfb](https://github.com/oneulddu/Retrine/commit/b20edfbf85cb3474d8c5f6d120a851cecf7e9976))
* Pixie 1.4로 업데이트하고 Spotify 9.2.0 대상 추가 ([7f15eb9](https://github.com/oneulddu/Retrine/commit/7f15eb9e9dcf22d4f467a6059aa4269eb3f27b38))
* Spotify 9.2.0 지원과 WireGuard 9.2.0 허용 ([b641f5c](https://github.com/oneulddu/Retrine/commit/b641f5cb2e4a552896558a4b7c0f26cdc7da0553))
* Spotify 9.2.0에서 Pixie 동작 허용 ([abed844](https://github.com/oneulddu/Retrine/commit/abed84400d16910d4dbbd7a7be2773b62c673220))
* WireGuard 사용 중에도 가사가 나오게 ([526dbdb](https://github.com/oneulddu/Retrine/commit/526dbdb3eed8841af42d20ee233ba8e38bfaa947))
* 음량 바를 재생 바와 같은 모양으로 ([cbd0c17](https://github.com/oneulddu/Retrine/commit/cbd0c17b36dbf77cf8ce8bb9e03e6a7edf8ce95b))
* 플레이어를 Apple Music처럼 다듬기 ([087cb82](https://github.com/oneulddu/Retrine/commit/087cb826cb52957bbc975e08666fceeee6647ef0))


### Fixes

* iPad 창 크기 전환 뒤 플레이어·캡슐 결함 ([5fe760a](https://github.com/oneulddu/Retrine/commit/5fe760a3042df47c809e98c8dd8bbfc5beb36e3c))
* iPad 탭바 뒤 검은 사각형 없애기 ([01fec99](https://github.com/oneulddu/Retrine/commit/01fec9947c0baf53c47791075c55ea66054b63a2))
* Spotify 9.2.0 보관함 머리글·작은 보관함 유지 ([69c9d33](https://github.com/oneulddu/Retrine/commit/69c9d33f257da5eebc528e9f9e4c6dec1962d3f9))
* Spotify 9.2.0에서 광고 차단·팔로우·좋아요 훅 유지 ([6933b2e](https://github.com/oneulddu/Retrine/commit/6933b2e5fe61ffee1480baf8464df0fa539f5de5))
* 같은 가사 교체에서 카라오케 줄 유지 ([2b9b827](https://github.com/oneulddu/Retrine/commit/2b9b827383158d2673f746abfbeabe2f245c9946))
* 대기열 '다음 곡' 제목이 두 겹으로 보이던 문제 ([f1619e4](https://github.com/oneulddu/Retrine/commit/f1619e405ab9ffd1c96bee0161f2f981157f43f6))
* 설정 검색에서 고른 페이지가 열리지 않던 문제 ([de6869a](https://github.com/oneulddu/Retrine/commit/de6869a4d2ad405a9e0890cdc53f90a4ac77cf8d))
* 업데이트 확인과 GitHub 링크를 Retrine 저장소로 ([44096e9](https://github.com/oneulddu/Retrine/commit/44096e98eab8fe552f4be63c31682401cc8dd4bf))


### Performance

* 홈 선반을 숨기면 생기던 레이아웃 반복 없애기 ([127204d](https://github.com/oneulddu/Retrine/commit/127204d7513572c42862a7644de00b6db5628faf))

## [1.0.0-beta.33](https://github.com/oneulddu/vitrine/compare/v1.0.0-beta.32...v1.0.0-beta.33) (2026-11-17)


### Features

* 페이지와 바를 Apple Music에 맞추기 ([279347a](https://github.com/oneulddu/vitrine/commit/279347ae8a0568ac9687e5a89161e31387bfa365))
* 플레이어와 가사를 Apple Music에 맞추기 ([2a39f9d](https://github.com/oneulddu/vitrine/commit/2a39f9dfcc91d24aebdbcc754a6f22e884f69ca3))


### Fixes

* 확장만 빠진 IPA에 '앱 수정 사항 없이 설치됨' 경고 안 띄우기 ([a9c7ed2](https://github.com/oneulddu/vitrine/commit/a9c7ed27006ccd79584e35b28983da32c928db48))


### Performance

* 백그라운드 배터리 소모 줄이기 ([264e6e9](https://github.com/oneulddu/vitrine/commit/264e6e9ac5576b9b64ce34535c18f4855a2ab993))

## [1.0.0-beta.32](https://github.com/oneulddu/vitrine/compare/v1.0.0-beta.31...v1.0.0-beta.32) (2026-11-16)


### Features

* Eevee 광고 차단 보강 가져오기 ([7ef73bd](https://github.com/oneulddu/vitrine/commit/7ef73bdf69cb44eaddf4c6328ecd70ad23b70117))
* PetitLyrics 가사 소스 추가 ([75c9f59](https://github.com/oneulddu/vitrine/commit/75c9f592b37d29c59b6ab8e5284db5acd4b03ce4))
* SponsorBlock 팟캐스트 구간 건너뛰기 ([3d2dcf6](https://github.com/oneulddu/vitrine/commit/3d2dcf6e25c18e200847d6d5de630553ceb55726))
* 오프라인 기기 관리에 Eevee 개선 가져오기 ([776e2b3](https://github.com/oneulddu/vitrine/commit/776e2b3ef3b83fc0e809bd7101445dfdfd6f2de1))
* 플레이어 메뉴에서 오디오 효과 바로 열기 ([1ed5ade](https://github.com/oneulddu/vitrine/commit/1ed5ade32d1100e1f1aa0bd171d622b37d5c1191))


### Fixes

* Gemini 모델 오류 안내와 기본 모델 교체 ([a8be71c](https://github.com/oneulddu/vitrine/commit/a8be71cbf275161fb983e10c348055eebfede9b0))
* SF Symbol 사용자 지정 탭을 실제 심볼로 표시 ([935de52](https://github.com/oneulddu/vitrine/commit/935de52bb9ec15392253abf6b72a0b94e15c70bc))
* Spotify 음절 단위 가사 표시와 곡 전환 시 가사 시계 ([3e301ac](https://github.com/oneulddu/vitrine/commit/3e301acb3d76fae3156fe879c7a1098abd2950be))
* 인증 정보가 늦게 와도 Canvas와 잠금 화면 아트워크 시작 ([769f647](https://github.com/oneulddu/vitrine/commit/769f647736b22279bd31546b774417ba7c62b5ad))

## [1.0.0-beta.31](https://github.com/oneulddu/vitrine/compare/v1.0.0-beta.30...v1.0.0-beta.31) (2026-11-16)


### Features

* AI 가사 번역 프롬프트 수정 설정 ([b03e315](https://github.com/oneulddu/vitrine/commit/b03e3157c214a535161bb0fa06ca0878dad6c37d))
* 배포 IPA에 앱 내부 WireGuard 기본 포함 ([52850c2](https://github.com/oneulddu/vitrine/commit/52850c2bd4a6362b506c23adadee18ce1e8aadcb))


### Fixes

* iPad 가로 캡슐 미니 플레이어 반복 배치로 멈추는 문제 ([af76299](https://github.com/oneulddu/vitrine/commit/af762993cfc2c57a8ca1cc7009a40b6dce984331))
* iPad 두 칸 플레이어가 열릴 때 반복 배치하지 않게 ([2c6a558](https://github.com/oneulddu/vitrine/commit/2c6a5588bb7107743c4353ca710c3aab0f0e5395))

## [1.0.0-beta.30](https://github.com/oneulddu/vitrine/compare/v1.0.0-beta.29...v1.0.0-beta.30) (2026-11-14)


### Features

* iPad 두 칸 플레이어와 캡슐 미니 플레이어 추가 ([ee259c9](https://github.com/oneulddu/vitrine/commit/ee259c969835e81b6be869ed77b9b67b3d533691))
* iPad에서 앨범·플레이리스트 커버를 제목 옆에 표시 ([0dfc112](https://github.com/oneulddu/vitrine/commit/0dfc112e9433358f90226e36bb347d04f4c04224))
* 커버에서 페이지를 여는 확대 전환 추가 ([286f5f1](https://github.com/oneulddu/vitrine/commit/286f5f1fbeb05084c66e655d0d24dbcf13c9d57b))

## [1.0.0-beta.29](https://github.com/oneulddu/vitrine/compare/v1.0.0-beta.28...v1.0.0-beta.29) (2026-11-14)


### Features

* Vitrine 화면 언어 선택 추가 ([437fe01](https://github.com/oneulddu/vitrine/commit/437fe013b986fbabacee73ee4192b05408073669))
* 탭바 Apple 기호 아이콘 스위치 추가 ([99754fe](https://github.com/oneulddu/vitrine/commit/99754fefac573ba28dd980bd08b89ac001749c83))
* 플레이어 재생 출처 숨기기 설정 추가 ([68e9deb](https://github.com/oneulddu/vitrine/commit/68e9debad2d73401c7fda6b2ac62e1e7d1428fc3))
* 홈 DJ 대사 유지·금요일 링·바로가기 유리 분리 ([8d0d03e](https://github.com/oneulddu/vitrine/commit/8d0d03ef1afc922d08c9e2fb1d66c1d6bbfa6480))


### Fixes

* 저장된 번역·앨범 소개 창이 뜨지 않던 문제 수정 ([a119a2f](https://github.com/oneulddu/vitrine/commit/a119a2f58988df4065a4665d58495bba05f6594a))
* 플레이어를 연 뒤 음질 배지를 다시 배치 ([c403631](https://github.com/oneulddu/vitrine/commit/c4036319368b4b2746ae73b771ecc8696fe53e59))

## [1.0.0-beta.28](https://github.com/oneulddu/vitrine/compare/v1.0.0-beta.27...v1.0.0-beta.28) (2026-11-13)


### Features

* AI 콘텐츠 배지와 가사 첫 배치 강조 보정 ([959c99a](https://github.com/oneulddu/vitrine/commit/959c99aa80b93f9972f2457da0c94e23e8b4e445))
* Connect 기기 음량 막대와 음량 막대 진동 ([5de22f2](https://github.com/oneulddu/vitrine/commit/5de22f22c98b14b881ac63962be9830331a32329))
* vitrine 링크·공유 시트로 Spotify 링크 열기 ([0ac287d](https://github.com/oneulddu/vitrine/commit/0ac287d70b3a306cb4121cd8e3ee6d68272b8bd5))
* 가사 매칭 개선과 영화 OST 제목 재검색 ([012ffc0](https://github.com/oneulddu/vitrine/commit/012ffc011fd378eebecfcaf0e7f0230236780240))
* 가사 번역 영구 보관과 내보내기·가져오기 ([af47d31](https://github.com/oneulddu/vitrine/commit/af47d314b6a11be0976dd602ba0eee84dea295e0))
* 대기열에 최근 재생 기록 표시 ([fc1ecb5](https://github.com/oneulddu/vitrine/commit/fc1ecb5e6f424d59a13bd2a4e07bc1201d3c89cc))
* 미니 플레이어 다음 곡·커버 모양·커버 탭 설정 ([1514bbd](https://github.com/oneulddu/vitrine/commit/1514bbdbf8be7a6f917a06b58429d86adf97b9fd))
* 앱 전용 WireGuard·프록시 실험 기능(WIREGUARD=1 빌드) ([ad63926](https://github.com/oneulddu/vitrine/commit/ad6392688f2a8a3f16cf553a0cde7508a4ee0cde))
* 잠금 화면 가사에 아트워크 전체 어둡게 옵션 추가 ([77e084a](https://github.com/oneulddu/vitrine/commit/77e084ada8851bfb5037fc243d033cc5de6b9fa2))
* 탈옥 환경 오디오 후킹을 ElleKit 인라인 훅으로 설치 ([238cee3](https://github.com/oneulddu/vitrine/commit/238cee3f34341f5340754ba8bc55597b78d13f6b))
* 플레이리스트 추천 곡·스크롤 제목 숨기기 설정 ([ad4271a](https://github.com/oneulddu/vitrine/commit/ad4271a984e1776c263832b1d6a95ce062f6c005))
* 플레이어 음질 표시 배지 ([711276b](https://github.com/oneulddu/vitrine/commit/711276b1d9a617f5c95735399718cc31157d709c))
* 한국어 번역 보완과 IPA 확장 제거 옵션 ([a516c02](https://github.com/oneulddu/vitrine/commit/a516c028325dd45a98ef14acf70296f7583d7fc0))


### Fixes

* 동영상 전환 버튼 숨기기가 적용되지 않던 문제 ([741a4cd](https://github.com/oneulddu/vitrine/commit/741a4cdb4c03dbd1101b8e2d30dd17c104ac0460))
* 번역 제거 후 가사 화면이 바로 돌아오지 않던 문제 ([b496b72](https://github.com/oneulddu/vitrine/commit/b496b7261910728df1ff78877a4c9445b235f752))
* 햅틱 엔진 정지·오류 후 복구 ([452d3cb](https://github.com/oneulddu/vitrine/commit/452d3cbd2e4fa4b95671932b20c83357d09f5b4c))

## [1.0.0-beta.27](https://github.com/oneulddu/vitrine/compare/v1.0.0-beta.26...v1.0.0-beta.27) (2026-11-06)


### Features

* upstream 탭·플레이어·헤더·DJ 개선 반영 ([b7987a1](https://github.com/oneulddu/vitrine/commit/b7987a1b179a82d51245fbf920db302022149f14))
* 가사 줄 생성 시간 예산과 TTML 괄호 배킹 보컬 분리 ([4707841](https://github.com/oneulddu/vitrine/commit/47078417ce4a96effb715fed8306be2a5fcf124d))
* 곡 차단·공유 카드·가사 표시 개선 추가 ([4e27144](https://github.com/oneulddu/vitrine/commit/4e271446fbe6167f1e21ff486a82502f28be6beb))
* 로컬 음악 아티스트·앨범·폴더 페이지 추가 ([8275390](https://github.com/oneulddu/vitrine/commit/8275390686ac6c55dd02e27e077674d9144619ea))
* 청취 통계 비교 차트와 연간 리캡 스토리 추가 ([24a99db](https://github.com/oneulddu/vitrine/commit/24a99db2ffdb4897141a7b276245434482f47645))


### Fixes

* 느린 가사 서버 때문에 뒤 소스 가사로 굳지 않게 ([56b58f2](https://github.com/oneulddu/vitrine/commit/56b58f2b60ee3445c6791e83b44d3e7d1e23a97f))
* 잠금 화면 가사 줄마다 깜빡임과 예전 여백 수정 ([7bd164a](https://github.com/oneulddu/vitrine/commit/7bd164a885942bf877398c69b32f25eae214e3f5))
* 잠긴 화면에서 Live Activity 가사가 멈추지 않게 ([7b5c7ce](https://github.com/oneulddu/vitrine/commit/7b5c7ce086b98789e72313b998df1fb1a2209a45))

## [1.0.0-beta.26](https://github.com/oneulddu/vitrine/compare/v1.0.0-beta.25...v1.0.0-beta.26) (2026-10-31)


### Features

* AutoMix 전환을 플레이어에 표시 ([598d35b](https://github.com/oneulddu/vitrine/commit/598d35b76e65fc2e8976d56358fc2b4902361125))
* 앨범 아티스트 얼굴과 트랙 ⋯ 색 추가 ([287715c](https://github.com/oneulddu/vitrine/commit/287715c86c15d1465d85eddd75edba4a218d7715))
* 앨범·아티스트 페이지에 beta.6 표현 추가 ([c6f0d5f](https://github.com/oneulddu/vitrine/commit/c6f0d5f53d8563ae769c9b5f22578e23ea2da1b7))
* 플레이어 설정에 고정 미리보기와 선택지 추가 ([8adf7f5](https://github.com/oneulddu/vitrine/commit/8adf7f577d0ab885bd37baec6de86580ff085fec))


### Fixes

* 크로스페이드 진행 막대 표시의 메인 스레드 멈춤 수정 ([15ddc37](https://github.com/oneulddu/vitrine/commit/15ddc37d4e87a105c51c974a1b45f802e19bb22e))
* 폰에서 나온 앨범 얼굴과 커버 경계선 수정 ([2661fa3](https://github.com/oneulddu/vitrine/commit/2661fa3ab2be62cc1bfb7595bd8bda1aa51099c2))

## [1.0.0-beta.25](https://github.com/oneulddu/vitrine/compare/v1.0.0-beta.24...v1.0.0-beta.25) (2026-10-29)


### Features

* 번역을 켜면 Spotify 가사 미리보기 자리에 번역 줄 표시 ([8c2f405](https://github.com/oneulddu/vitrine/commit/8c2f405726fc0ddd44816329f57978182d144c14))
* 커버 아래 가사 줄에 번역 붙이기 ([fd7a149](https://github.com/oneulddu/vitrine/commit/fd7a149ece51cb9da1dad9a5d101000c334384c8))


### Fixes

* AI 번역이 일부 줄만 채우고 비던 문제 ([d1ceaa9](https://github.com/oneulddu/vitrine/commit/d1ceaa90334f9f5cd518b99cf4c05feea79f825b))
* 가사창을 연 채 곡을 넘기면 가사가 옆으로 밀리던 문제 ([e52c771](https://github.com/oneulddu/vitrine/commit/e52c771d636516cfd3b1fa299560f99d79ec339a))
* 잠금 화면 가사 폭·반짝임 고치고 앨범아트 위 배치 추가 ([4f74191](https://github.com/oneulddu/vitrine/commit/4f74191f6d387ebbc05c4824c0f4eea2c20c4d08))

## [1.0.0-beta.24](https://github.com/oneulddu/vitrine/compare/v1.0.0-beta.23...v1.0.0-beta.24) (2026-10-29)


### Features

* Liveprog CPU 제한·시작 시간 제한 추가 ([d3866e3](https://github.com/oneulddu/vitrine/commit/d3866e3f0a195b2a70f5c9ac54edb27d4867ad3c))
* 길게 눌러 빨리 듣기 켜기·속도 설정 추가 ([0e2659d](https://github.com/oneulddu/vitrine/commit/0e2659d03142a821b0af2c5a1022a3ec09b203e0))
* 로컬 파일 정보 찾기 추가 ([461a9bc](https://github.com/oneulddu/vitrine/commit/461a9bcf0e34d4edc6067e81fd1ba61af96a7e69))
* 로컬 파일로 오디오 가져오기 추가 ([8c66bc5](https://github.com/oneulddu/vitrine/commit/8c66bc5e3b05ddca10817c56b3bd4dbcd4b62efc))
* 받은 커버·아티스트 사진 지우기 추가 ([904c247](https://github.com/oneulddu/vitrine/commit/904c2479a9aafb5d7bc32c645f3d7c1b144f2873))
* 비주얼라이저에 Poster·Cut 가사 스타일 추가 ([d49a921](https://github.com/oneulddu/vitrine/commit/d49a921a86ac273e7fe7aed488435a4c865679ff))
* 음악 앱처럼 플레이어 닫기 추가 ([aba7566](https://github.com/oneulddu/vitrine/commit/aba7566e64c9b374c8d0aecce61ea63941c4d19c))
* 잠금 화면 가사 Messages·Vinyl 배치 추가 ([ca50ec3](https://github.com/oneulddu/vitrine/commit/ca50ec3defde91eff71e83b4eb09ea7e46e068ab))
* 최소화한 미니 플레이어에 아티스트 줄 추가 ([b5fa607](https://github.com/oneulddu/vitrine/commit/b5fa607c18517ab2c1f754673a9430121212ec88))
* 출력 기기별 효과 프리셋·헤드폰 형태 필터 추가 ([19ae25f](https://github.com/oneulddu/vitrine/commit/19ae25f95e75a70d8d6b25cf3d15fd9d746c0b89))
* 클립 없는 곡의 전체 화면 커버 추가 ([97d348e](https://github.com/oneulddu/vitrine/commit/97d348ef962d1d0688ef8fac316a2be38ce93976))
* 클립 없을 때 비주얼라이저·스타일 섞기 추가 ([06d76fb](https://github.com/oneulddu/vitrine/commit/06d76fbb38c3dea5db9e423395ecf2ab4f079166))
* 페이지 헤더 스크롤 흐림·둥근 재생 버튼 추가 ([9282b1e](https://github.com/oneulddu/vitrine/commit/9282b1e4483572d1dd14a166ebc966b3ad2458b1))
* 홈 필터에서 팟캐스트·오디오북 칩 숨기기 추가 ([1fcb58d](https://github.com/oneulddu/vitrine/commit/1fcb58d96d52d60777d95d65da23da33d0180f37))


### Fixes

* Poster·Cut 글자가 커버·제목과 겹치지 않게 함 ([c345291](https://github.com/oneulddu/vitrine/commit/c34529117721664bf30e3c7e2f655c1dcc80d843))
* Poster·Cut 줄이 보일 때 실기기에서도 커버를 숨김 ([6b4704b](https://github.com/oneulddu/vitrine/commit/6b4704be47bd038297943aee60072d0753fd5880))
* Sing이 미리 소리를 자르지 않고 꺼진 뒤 리버브를 멈추게 ([3f9e8c5](https://github.com/oneulddu/vitrine/commit/3f9e8c50895d4ae52c40a59ce002e48d8a2e18b9))
* 가사 끝까지 스크롤, 빠진 줄만 다시 번역, 언어 감지를 메인 밖으로 ([514182a](https://github.com/oneulddu/vitrine/commit/514182ab9bbb2675c7a17663e8d3af55db2d1b0e))
* 강조색 전환이 기존 컨트롤을 놓치지 않고 애니메이션마다 할당하지 않게 ([a4a429d](https://github.com/oneulddu/vitrine/commit/a4a429dc5b5e7eef0b95213f5428be413621f591))
* 곡 도중 번역 언어를 바꾸면 이전 언어 번역을 바로 떼기 ([f9b62d7](https://github.com/oneulddu/vitrine/commit/f9b62d791107e796691991f40588c09024bc4b11))
* 공용 protobuf 디코더에 필드 개수 한도 추가 ([6c6e97a](https://github.com/oneulddu/vitrine/commit/6c6e97a656158f6798aa9097e48f36ed179f1087))
* 기본 강조색의 커버 따라가기와 재생 바 글자 크기 변경 ([9f2aa61](https://github.com/oneulddu/vitrine/commit/9f2aa617be3413b2d8b339ac0ec8b8cfe831e80f))
* 늦은 AutoEq 다운로드가 새 EQ를 덮지 않고 저장 창이 새지 않게 ([0a63b8c](https://github.com/oneulddu/vitrine/commit/0a63b8ca7e6da7687f37c7488dadd8d960bdcd1c))
* 대기 중인 메뉴 요청이 모드 패널을 Spotify 시트로 삼키지 않게 ([33df863](https://github.com/oneulddu/vitrine/commit/33df8633d4867ebf36e80926e7f992eab3de1a0d))
* 로컬 곡 커버 갱신, 가사 가져오기·글꼴 등록을 메인 밖으로 ([484290b](https://github.com/oneulddu/vitrine/commit/484290b6d25fe0bf857590afb9c03a419667bb22))
* 미리 받기 판정을 공용 판독기로 읽고 검색 기록의 룩 식별자 갱신 ([e4e982d](https://github.com/oneulddu/vitrine/commit/e4e982d0aa659c2f9cb10e78e9310c447f24d79f))
* 번역 호출이 없던 파일의 화면 문구를 한국어로 연결 ([59e4a03](https://github.com/oneulddu/vitrine/commit/59e4a03732e9225121c8159bba0e6cfdd2f02acb))
* 보관함 RTL 구분선과 한 글자 플레이리스트 제작자 이름 ([bffe6ac](https://github.com/oneulddu/vitrine/commit/bffe6ac911d03403c8e83d2556190b720a30d1a0))
* 설정 미리보기 카드를 오른쪽→왼쪽 언어에서 좌우 반전 ([f0a128d](https://github.com/oneulddu/vitrine/commit/f0a128d22ae13e323fafd0767e375ed6272c0bfb))
* 설정의 지금 재시작이 듣던 곡 기록을 잃지 않게 ([1498ea8](https://github.com/oneulddu/vitrine/commit/1498ea8baa582a8ff3666a52ee0887657a42307d))
* 시각화가 가사 뒤에서 주사율을 낮추지 않고 남은 줄을 지우게 ([d118f87](https://github.com/oneulddu/vitrine/commit/d118f8747181e3f4d68cc58440406107a476a9a0))
* 시트가 늦게 떠도 메뉴 선택이 사라지지 않게 ([0775c19](https://github.com/oneulddu/vitrine/commit/0775c19f75f7b84df5d7271a662c517e12325fde))
* 실기기에서 음악 앱식 닫기가 켜지지 않던 문제 ([6bb9eab](https://github.com/oneulddu/vitrine/commit/6bb9eab3f7cc74d625c1a63adf480da3dfbe9992))
* 액션 줄 미러가 Spotify가 끈 버튼을 켜진 것처럼 쏘지 않게 ([254d88a](https://github.com/oneulddu/vitrine/commit/254d88a5701670f7268f80a38b895c191e82357c))
* 오프라인 가사 번역을 고른 언어와 맞을 때만 복원 ([dd2efb2](https://github.com/oneulddu/vitrine/commit/dd2efb2749bdd5788727ef17243319a29147b647))
* 오프라인 가사 저장소가 공급자 번역과 출처 링크를 보관 ([8c061bc](https://github.com/oneulddu/vitrine/commit/8c061bc5db664763661f8d2e62919d95a1df9fd7))
* 잠금화면·Live Activity가 저장된 번역을 맞게 따르고 낡은 클립을 버리게 ([66fa4ce](https://github.com/oneulddu/vitrine/commit/66fa4ce2de24a61c5a398e018709141ccc23b818))
* 재생 기록이 꺼진 동안 들은 시간을 기록하지 않게 ([1631abd](https://github.com/oneulddu/vitrine/commit/1631abdfdffc7848e18eb5d820c6eb2abe70fea1))
* 재생 바가 " • " 든 제목을 잘못 나누지 않게 ([9f0eb96](https://github.com/oneulddu/vitrine/commit/9f0eb967fe638afae773966e8332563e9645c252))
* 줄바꿈된 한자어 읽기를 줄마다 나눠 표시 ([7974b31](https://github.com/oneulddu/vitrine/commit/7974b318ec535dbe7665c36491043716548f97f5))
* 초대 링크의 pt를 지키고 광고 표시는 광고 숨기기에서만 처리 ([cb61765](https://github.com/oneulddu/vitrine/commit/cb61765e3240e1ffaf321d6fb88186a2161aa5e9))
* 키체인 삭제 실패를 성공으로 처리하지 않게 ([12f06c2](https://github.com/oneulddu/vitrine/commit/12f06c287e93bc3f57dd7ca1f125c912d8f7ca64))
* 한 곡 반복과 같은 곡 연속 재생을 따로 세기 ([a62652b](https://github.com/oneulddu/vitrine/commit/a62652b2ec23d109a2d75361257cc41abf2ac665))


### Performance

* PiP 가사 글꼴이 메인에서 Core Text 등록을 하지 않게 ([f476912](https://github.com/oneulddu/vitrine/commit/f47691262e160a84ea9dda205e196fa2dec27e5d))
* PiP 설정 미리보기를 메인 밖에서 그리고 최신 것만 표시 ([f3beacf](https://github.com/oneulddu/vitrine/commit/f3beacf86a5b2af67a35373a3d1211aa43ca60b2))
* 가사 소스 해석과 LRCLIB 고르기를 메인 스레드 밖으로 ([69adbd2](https://github.com/oneulddu/vitrine/commit/69adbd226203cb09ea7ac287c5ba7b2ae6a8474b))
* 글꼴 화면이 등록을 기다리지 않고 늦은 로컬 커버를 반영 ([6ce7e9c](https://github.com/oneulddu/vitrine/commit/6ce7e9cae1f8551ca7b48c2ad56dab241d2b6a3a))
* 설정 화면이 레이아웃마다 창 전체를 훑지 않게 ([06b9322](https://github.com/oneulddu/vitrine/commit/06b9322050589aeb993ec4d2838079b20d106f43))
* 앨범 행의 E 배지를 바뀔 때만 다시 그리기 ([93ee5d6](https://github.com/oneulddu/vitrine/commit/93ee5d67b864e4c5cc4454754cfaf1a1fde40452))
* 재생 바가 레이아웃마다 큐 전체를 다시 훑지 않게 ([fe9f14d](https://github.com/oneulddu/vitrine/commit/fe9f14d427220cd6c21bd1a20e25e02dd8eaafd6))

## [1.0.0-beta.23](https://github.com/oneulddu/vitrine/compare/v1.0.0-beta.22...v1.0.0-beta.23) (2026-10-28)


### Features

* QQ 단어 타이밍·Spotify 재생 수·설정 검색 등 추가 ([291e0f0](https://github.com/oneulddu/vitrine/commit/291e0f0370ad573f464d000914a01ac7fd184b72))
* 곡별 효과 기억·앨범 노트·아티스트 아트워크 등 추가 ([95cc67c](https://github.com/oneulddu/vitrine/commit/95cc67c131e913914d0af30e24abbe306fc07e1a))
* 미리 받기 조건·한글 발음·키보드 단축키 등 7가지 추가 ([c044265](https://github.com/oneulddu/vitrine/commit/c0442651147994d8996a353e7916804d3cbc8154))


### Fixes

* install.sh가 설치할 iPhone을 JSON과 PHONE_UDID로 고름 ([505957f](https://github.com/oneulddu/vitrine/commit/505957f7e5edbbccb362c804b462a1afa115dbfc))
* Sing 명령 상태 경합·모델 다운로드 취소 경쟁 수정, 비활성 워커 정지 ([1b8ddf8](https://github.com/oneulddu/vitrine/commit/1b8ddf8a509e10563acfff01c397fa94d94dcbee))
* 가사 요청 실패 로그에 자격 증명이 담긴 URL을 남기지 않게 ([a18f441](https://github.com/oneulddu/vitrine/commit/a18f441fddb3d81d4908e3943a97025da5553128))
* 가사 응답의 null·과대값·잘린 TTML에 견디고 캐시 오류 수정 ([476682f](https://github.com/oneulddu/vitrine/commit/476682f7216c1108535153790260d48b3398751a))
* 가사 측정 경합·AI 메뉴 곡 혼동 수정, Fluid 120Hz 제한 해제 ([4713459](https://github.com/oneulddu/vitrine/commit/471345903f8d49b841d96d1c6cb56c6835f7ae03))
* 같은 리포트를 두 번 열 때 새 내용이 덮여쓰이지 않게 ([5a5a018](https://github.com/oneulddu/vitrine/commit/5a5a018b7dc66722b325d496fd6f36a8f52afd7c))
* 곡이 바뀐 뒤 이전 곡 언어 메뉴가 현재 곡을 바꾸지 않게 ([e751358](https://github.com/oneulddu/vitrine/commit/e751358f0c6ca982cfadd580940e676b746ef45a))
* 글꼴 가져오기가 그사이 바뀐 글꼴 선택을 덮어쓰지 않게 ([eef1d59](https://github.com/oneulddu/vitrine/commit/eef1d593ebdc605cc2b02d3e1ab3081cdface68a))
* 네이티브 앨범 아트워크 탭·커버 없는 곡의 배경 바로잡기 ([da10186](https://github.com/oneulddu/vitrine/commit/da101869b5d5d1bd373e4dfef335e2bee5f96974))
* 드라이버 토큰이 로그·내보내기·진단에 새지 않게하고 한 번 교체 ([2c085ea](https://github.com/oneulddu/vitrine/commit/2c085ea74c3609b036444b3913dd9d8f40684e0b))
* 드라이버의 읽기 전용 pref가 로그 대기 기준점을 옮기지 않게 ([26b62c0](https://github.com/oneulddu/vitrine/commit/26b62c03935dc2af16e21a7a4e638f2c4ff5609a))
* 로컬 가사 뷰어가 빠른 곡 전환에서 가사를 두 벌 보여주지 않게 ([fdc1407](https://github.com/oneulddu/vitrine/commit/fdc1407310f1821f78537b33d1a5528cb71a2418))
* 로컬 곡 커버를 메인 밖에서 읽고 첫 읽기 실패를 복구 ([ca12a17](https://github.com/oneulddu/vitrine/commit/ca12a17de561dc65110a85537d96b4bd2bf6fb7c))
* 무료 글꼴 다운로드가 그사이 바뀐 글꼴 선택을 덮어쓰지 않게 ([14e9109](https://github.com/oneulddu/vitrine/commit/14e91091c12a9bdfd8f70bb64bd9363f1a4713a7))
* 비활성 메뉴 행 실행·아티스트 섹션 높이·한 글자 앨범 제목 수정 ([3bb343a](https://github.com/oneulddu/vitrine/commit/3bb343a6baa2de5ca3589a4e010a4fc056624d31))
* 설정 미리보기에서 Colours 배경이 단색으로 멈추지 않게 ([281c1cc](https://github.com/oneulddu/vitrine/commit/281c1cc50f15e88cd75a3a8025174fe2666def5d))
* 스타일 미리보기 라벨·같은 앨범 Halo 커버·다운로드 글리프·가사 탐색 고정 수정 ([330cfec](https://github.com/oneulddu/vitrine/commit/330cfec775d0565f879514e8927327f37d44051b))
* 시계 변경에 흔들리지 않는 청취 시간, 폰트·커버 가져오기를 메인 밖으로 ([d27302c](https://github.com/oneulddu/vitrine/commit/d27302ce0ab0b6ccbc32ba790502468e9adc8252))
* 오디오 출력 전환 중 DSP 동시 렌더·감쇠 누락·유닛 누수 수정 ([4516dfa](https://github.com/oneulddu/vitrine/commit/4516dfa6d2ecc8263e12b2dcca2bec430dbccc8c))
* 음절 단위 가사 단어가 줄 끝에서 갈리지 않게 ([dcfb0b8](https://github.com/oneulddu/vitrine/commit/dcfb0b8c8ef15308b66aec1be5c2939f869e966d))
* 일시정지한 새 곡을 잠금화면이 이전 곡으로 되돌리지 않게 ([4dabac9](https://github.com/oneulddu/vitrine/commit/4dabac99d4994bd41c0e0e1dc9273ac6cc517fc5))
* 잘못된 설정값 실행 크래시와 What's New·투어·리포트 오류 수정 ([ecdd00b](https://github.com/oneulddu/vitrine/commit/ecdd00be256b8d02c353fec15742fc877c1f3a60))
* 잠금화면 가사·아트워크의 낡은 상태와 번역 누락 바로잡기 ([3a17a7c](https://github.com/oneulddu/vitrine/commit/3a17a7ccd1eb2fd8fdc8438a7629d0d4a647edfc))
* 잠금화면 커버를 기본 아트워크 우선·교정 가능하게, URI 로딩은 병렬로 ([fad8d27](https://github.com/oneulddu/vitrine/commit/fad8d27e9a0bc254091894b01df79b988a98a5f1))
* 재사용된 홈 카드에 바로가기 타일 스타일이 되살아나지 않게 ([116a6f0](https://github.com/oneulddu/vitrine/commit/116a6f0bc20a552519e1e370d1f280ce70665357))
* 재생 통계가 늦게 도착한 곡 메타데이터를 기록 ([541a988](https://github.com/oneulddu/vitrine/commit/541a98879a205362b8caaaa4a5644b5da20d668e))
* 정수 출력 클리핑·Lossless 메인 파일 작업·꺼진 출력 제어 비용 수정 ([7e22e3e](https://github.com/oneulddu/vitrine/commit/7e22e3e9a3cb1f93f9e4fc4e45c804d391330c59))
* 청취 기록이 실패·강제 종료·가져오기 중에 사라지지 않게 ([8e49753](https://github.com/oneulddu/vitrine/commit/8e49753b79580f8867136c6f90f5fd90f82b53b7))
* 커버 아래 가사 줄이 Spotify 미리보기와 겹치지 않게 ([f262802](https://github.com/oneulddu/vitrine/commit/f262802ec1554824d05610c466e7c8405703a237))
* 탭 탐색 확인이 다음 곡·빠른 재생에서 다시 탐색하지 않게 ([436aadb](https://github.com/oneulddu/vitrine/commit/436aadbe41b0ffc494318e67b29a23a9b60f5100))
* 탭 하나일 때 최소화 막고 탭 아이콘·미리보기 갱신 바로잡기 ([44429ee](https://github.com/oneulddu/vitrine/commit/44429ee290ef032256d7d41d15cbbbab8467f198))
* 플레이어 사진 배경을 메인 밖에서 준비하고 늦은 가져오기가 새 선택을 덮지 않게 ([46db1c7](https://github.com/oneulddu/vitrine/commit/46db1c765e9564e9a65ddc3eedccdbbadb407bd3))
* 홈 모델이 없을 때 Top picks 오선택 반복과 ⋯ 레이아웃 진단 비용 제거 ([27e4fd3](https://github.com/oneulddu/vitrine/commit/27e4fd3c94c7780383463efd0692d6fef23c3640))


### Performance

* 가사 PiP·잠금화면이 저장된 번역을 메인 밖에서 읽게 ([46e6d80](https://github.com/oneulddu/vitrine/commit/46e6d805bacbdaa92e6e8271a35d1436f4a7ce35))
* 가사 단어 조립을 선형으로, 로컬 LRC 조회를 메인 밖으로, 실패 기록에 상한 ([4f766d6](https://github.com/oneulddu/vitrine/commit/4f766d6a3ab1120c0f214d7c01f1d03afe4b36f3))
* 가사 목소리 정렬을 선형으로, Spicy·Deezer 키체인을 한 번만 읽게 ([fcd4baa](https://github.com/oneulddu/vitrine/commit/fcd4baae17a4aa361a486193a548cb067459c906))
* 가사 상태가 그대로면 사진 배경을 다시 꾸미지 않게 ([167d37c](https://github.com/oneulddu/vitrine/commit/167d37c74eafaf91486d4f9adea487f63996e70a))
* 번역 서비스 키 표시가 매초 키체인을 조회하지 않게 ([41f2d50](https://github.com/oneulddu/vitrine/commit/41f2d50e388dd684255d3cf03a96d684204a0912))
* 앨범 재생 횟수가 곡마다 전체 기록을 다시 세지 않게 ([f1ef66d](https://github.com/oneulddu/vitrine/commit/f1ef66d83f5c3b648560012448c20c986bfef11b))
* 잠금화면 모션 캐시 작업을 메인 밖으로 옮기기 ([dde2575](https://github.com/oneulddu/vitrine/commit/dde257593a1ef1edcaefa28b9a46210a8ce90ed8))
* 저장된 번역 요약을 메인에서 매초 다시 세지 않게 ([230d147](https://github.com/oneulddu/vitrine/commit/230d14794fbb5a916bd6fd8e8742707d04556d78))

## [1.0.0-beta.22](https://github.com/oneulddu/vitrine/compare/v1.0.0-beta.21...v1.0.0-beta.22) (2026-10-25)


### Features

* a 20th Anniversary app icon to pick in Appearance ([#69](https://github.com/oneulddu/vitrine/issues/69)) ([bd88494](https://github.com/oneulddu/vitrine/commit/bd8849475541cf8b01ed164de5a92805be295b5b))
* a Full bleed covers switch for album and playlist pages ([#123](https://github.com/oneulddu/vitrine/issues/123)) ([aead201](https://github.com/oneulddu/vitrine/commit/aead201b043ee8a6ed70b08a0f6727e322dc6ef9))
* a switch shows the Top picks heading on the redesigned Home ([#129](https://github.com/oneulddu/vitrine/issues/129)) ([7b40843](https://github.com/oneulddu/vitrine/commit/7b40843cbdc6b06fdc2ee05f36eeb8e089881e19))
* Hide the controls can keep the title over the lyrics ([#133](https://github.com/oneulddu/vitrine/issues/133)) ([68c5aaf](https://github.com/oneulddu/vitrine/commit/68c5aafd5bb1896ea8cce51079ae7768d88d6c80))
* Hide upsells and Hide ads cover the flags new in 9.1.94 ([b2409e9](https://github.com/oneulddu/vitrine/commit/b2409e9e5c9143bbe412af698ab7fa99c21a3195))
* Labs shows only the flags this Spotify has, and adds the agent button ([e0791fb](https://github.com/oneulddu/vitrine/commit/e0791fb8ccd4b0b57f9350b5338745a4aebc89e4))
* lock screen lyrics can show the line's translation ([#130](https://github.com/oneulddu/vitrine/issues/130)) ([0dc24ae](https://github.com/oneulddu/vitrine/commit/0dc24aed7df91776c1f84037818b4bf5e83c098c))
* **lyrics:** bump Gemini to 3.8 Flash and add thinking and timeout settings ([#102](https://github.com/oneulddu/vitrine/issues/102)) ([067d3bf](https://github.com/oneulddu/vitrine/commit/067d3bfa61749c8c46de1f74a606ade217e79cf6))
* prompt to download missing languages with native sheet and Translate settings fallback ([#105](https://github.com/oneulddu/vitrine/issues/105)) ([11de324](https://github.com/oneulddu/vitrine/commit/11de3249b0f9d792d7253c0a84dfdad912070590))
* Spoof Premium adds shuffle settings, smart shuffle in Jams and Automix ([0482bf6](https://github.com/oneulddu/vitrine/commit/0482bf6d5fc57e709430633da112436f39af8598))
* Spoof Premium drops more of Free's limits, Hide upsells hides 4 more ([a93fd9e](https://github.com/oneulddu/vitrine/commit/a93fd9ef16cd316826511002c5f0511d8033e1dc))
* Spoof Premium shows the DJ in more countries (experiment) ([259074d](https://github.com/oneulddu/vitrine/commit/259074dbbf230c51bdf4ec6aa99fee87986881ee))
* Spoof Premium turns off the DJ's Premium-only flag, Labs adds auto mix ([d556d38](https://github.com/oneulddu/vitrine/commit/d556d3899a22749fca5d99a68070ca8942468601))
* switches to hide shuffle and repeat on the redesigned player ([#120](https://github.com/oneulddu/vitrine/issues/120)) ([14da2d2](https://github.com/oneulddu/vitrine/commit/14da2d286c390d179d964aaad6286fbad08180ea))
* the player footer uses the Music app's AirPlay and queue glyphs ([#125](https://github.com/oneulddu/vitrine/issues/125)) ([0524388](https://github.com/oneulddu/vitrine/commit/05243887151ceb3f9530533480fd078254618c9f))
* the redesigned Home title can stay at the top as Home scrolls ([#121](https://github.com/oneulddu/vitrine/issues/121)) ([ed3d94e](https://github.com/oneulddu/vitrine/commit/ed3d94ee1566c0a1a5e256b79ea5a6e3ee64f501))
* 가사에서 부르는 줄 바로 옆 줄은 선명하게 두고 두 줄부터 흐림 ([765ff56](https://github.com/oneulddu/vitrine/commit/765ff565838573475f512f4cf378cdf49d9ca51a))
* 앨범 버튼 줄 가운데 정렬과 다운로드·⋯ 유리 캡슐, 탭바 아이콘만 기본값 ([e86d350](https://github.com/oneulddu/vitrine/commit/e86d35074879bf329f74cff9cb1b2342282d9a32))
* 움직이는 아트워크 위 잠금화면 가사를 밝은 영상에서도 읽히게 개선 ([9f8c034](https://github.com/oneulddu/vitrine/commit/9f8c0347e7b49a0db02f00a45eab3fb06292a25b))
* 잠금화면 가사 레이아웃 선택, 긴 가사 넘침 방지, 움직이는 아트워크 어둡기를 여러 프레임 기준으로 ([ed7987f](https://github.com/oneulddu/vitrine/commit/ed7987f9b2068433a1454c54a3ba2e62a1cf6f27))
* 잠금화면 가사를 흐린 커버 배경과 왼쪽 정렬 레이아웃으로 변경 ([51978ca](https://github.com/oneulddu/vitrine/commit/51978ca6a737d4d3f42c6c760a07c2fd20afe2bc))


### Fixes

* an imported LRC file stays the song's lyrics with word timing preferred ([#119](https://github.com/oneulddu/vitrine/issues/119)) ([83ac863](https://github.com/oneulddu/vitrine/commit/83ac863ec107b5fa1da7013d1c193fadd7606b0c))
* crossfade and AutoMix reach the player under Spoof Premium ([#127](https://github.com/oneulddu/vitrine/issues/127)) ([674e6b6](https://github.com/oneulddu/vitrine/commit/674e6b691795d17fb349e6ce278f7e6bd1cc81b4))
* cut the work hooks do on every frame, layout pass and player report ([#96](https://github.com/oneulddu/vitrine/issues/96)) ([ae17609](https://github.com/oneulddu/vitrine/commit/ae17609936010764ba57da746dfb1745fc180059))
* Fluid keeps a dark cover's colors, and the lyrics blur is not gray ([#124](https://github.com/oneulddu/vitrine/issues/124)) ([9ceef37](https://github.com/oneulddu/vitrine/commit/9ceef370981b63e2566d635b1cd050bcb1f0b79c))
* Gemini 발음·설명 작업에 고른 타임아웃과 thinking 설정 적용, 잠금화면 가사 지연값 동시 접근 수정 ([8aa8b88](https://github.com/oneulddu/vitrine/commit/8aa8b88cba7d1ad12ccee0a0b359c268873a7005))
* keep Canvas in shared stories while the redesign hides it ([#131](https://github.com/oneulddu/vitrine/issues/131)) ([722e908](https://github.com/oneulddu/vitrine/commit/722e9083ba458b77537c4df022b265a56531d752))
* let Siri read the login in sideloaded builds ([#143](https://github.com/oneulddu/vitrine/issues/143)) ([44b285e](https://github.com/oneulddu/vitrine/commit/44b285e2697e1f3f3ac41c930d81cc1325b0082b))
* Make audio hook features work in LiveContainer ([#59](https://github.com/oneulddu/vitrine/issues/59)) ([81dd6f5](https://github.com/oneulddu/vitrine/commit/81dd6f52c247ba067433b9cda475953bc270096c))
* Sing 화면 소리 크기가 창 경계에서 빠지지 않게 수정 ([cbf1fe5](https://github.com/oneulddu/vitrine/commit/cbf1fe59c84ef0b07cac7ee8f0c477f3a6df603f))
* **speed:** recover from buffer starvation during high-speed playback ([#103](https://github.com/oneulddu/vitrine/issues/103)) ([0d75bf0](https://github.com/oneulddu/vitrine/commit/0d75bf0a2ae36ad0afc42c2291d0658afb7bad06))
* the animated cover is dimmed only where text sits ([#132](https://github.com/oneulddu/vitrine/issues/132)) ([99ed3a4](https://github.com/oneulddu/vitrine/commit/99ed3a4345599e4bca3342ff077a54f32a17d607))
* the player opens without a flash and closes onto its mini player ([#122](https://github.com/oneulddu/vitrine/issues/122)) ([e4baa5b](https://github.com/oneulddu/vitrine/commit/e4baa5be06a53a8ff631a3dd587ec7ec24df325b))
* 가사 소스가 null 길이·플래그에서 죽지 않게 ([78cb34b](https://github.com/oneulddu/vitrine/commit/78cb34ba09f813f01d5522744ed672b863d85b6a))
* 백그라운드에서 넘긴 곡의 가사가 돌아왔을 때 사라지지 않게 ([2600f6d](https://github.com/oneulddu/vitrine/commit/2600f6d52a4614481d39ecd8e2d6e17cd973ed04))
* 앨범 페이지가 나타날 때 ⋯가 맨 글자로 보이지 않게, RTL에서 캡슐을 왼쪽에 ([d0d26d6](https://github.com/oneulddu/vitrine/commit/d0d26d6bb6dda171fbac7e1ab62cf1626d013367))
* 앨범 하단 섹션이 높이를 계속 다시 재며 멈추지 않게 ([e586595](https://github.com/oneulddu/vitrine/commit/e586595d4bf7db471ccbfee323e884209b07f50d))
* 업스트림 이식 후 빌드·하네스 정리 ([4c3c33b](https://github.com/oneulddu/vitrine/commit/4c3c33b3173ed6abe48e3b12ec74685b7d67fff1))
* 잠금화면 가사 설정 변경 감지를 여러 스레드에서 동시에 받아도 안전하게 ([8ed9e38](https://github.com/oneulddu/vitrine/commit/8ed9e38f3e8cf5987c161be8fa5423223ee6c0bd))
* 차단 카운터가 요청 훅에서 설정을 쓰지 않게 ([821cfed](https://github.com/oneulddu/vitrine/commit/821cfed271f1ddef42cca67ce702e7840ad2e17f))
* 플레이어 배경 미리보기 연타 크래시와 볼륨 줄 깜빡임 수정 ([f6ed07c](https://github.com/oneulddu/vitrine/commit/f6ed07c75e9d8a434351d8bee76a4d7131045cc0))

## [1.0.0-beta.21](https://github.com/oneulddu/vitrine/compare/v1.0.0-beta.20...v1.0.0-beta.21) (2026-10-24)


### Features

* Add to Queue on an album page's menu with Spoof Premium ([#88](https://github.com/oneulddu/vitrine/issues/88)) ([9af97fd](https://github.com/oneulddu/vitrine/commit/9af97fd08705e4bd3c2230910a45b53910bd654e))
* AI 연결 진단과 번역 테스트를 분리하고 오류 정보 보호 ([2717239](https://github.com/oneulddu/vitrine/commit/2717239796b16b5b1db4800ead8df093dcc474db))
* Automatic in Lyrics Source, and a switch to prefer word-by-word timing ([b5984fa](https://github.com/oneulddu/vitrine/commit/b5984fa528b5782f9e33ddb9439d2c185c6af6df))
* Claude·Gemini 모델 목록을 여러 페이지까지 불러오기 ([98d4c6a](https://github.com/oneulddu/vitrine/commit/98d4c6aeaa5022055b2151f6e53fde2ae5f809db))
* Genius gives untimed lyrics for a track no other source has ([6cd4661](https://github.com/oneulddu/vitrine/commit/6cd4661c6603278d38eebbc342eaa4b3384e3e75))
* iPad에서 가사를 커버 옆에 배치하고 하드웨어 키보드 단축키 추가 ([aa59326](https://github.com/oneulddu/vitrine/commit/aa5932672e5f031f06864aee03d769dcdfb618c1))
* LRCLIB lyrics time each word when the record carries a Lyricsfile ([2f29c5a](https://github.com/oneulddu/vitrine/commit/2f29c5af10c756f782eb0372f8f9d290ed50cba8))
* pick the lyrics source for the playing song from the redesigned player's ⋯ ([fd8bf23](https://github.com/oneulddu/vitrine/commit/fd8bf23ecaff8bc7ab8da0401b2ce9f77bd17442))
* PiP 글꼴 설정에 고정 미리보기와 접근성 레이아웃 추가 ([7f622b4](https://github.com/oneulddu/vitrine/commit/7f622b4f1ac250433d15905bf8f032d52e1cc9fe))
* Search·Playlists 설정 페이지와 플레이리스트 전체 화면 커버 추가 ([2e39a19](https://github.com/oneulddu/vitrine/commit/2e39a1940af3dc27cf534d4591b632691576fb7c))
* split tabs as their own list ([81be885](https://github.com/oneulddu/vitrine/commit/81be885fc7b2caab3155dc9c372941fafe59f5f8))
* the songs liked by one artist get the redesigned playlist page ([e5f2215](https://github.com/oneulddu/vitrine/commit/e5f2215ae2a2d221ff02c21adec2e829d34a4545))
* Vitrine 앱 아이콘 색 변형 네 가지 추가 ([efe2224](https://github.com/oneulddu/vitrine/commit/efe22249868b586f5d1f4cb2f25245f15306829c))
* Workshop의 가사 스타일 행에 새 기능 표시 ([6b4bf05](https://github.com/oneulddu/vitrine/commit/6b4bf055ed051acced0f3d50c205b8a585a5c28a))
* 가사 번역 지시문에 자연스러운 문체와 줄별 의미 보존 기준 추가 ([490db1b](https://github.com/oneulddu/vitrine/commit/490db1bef4306c15bc7570522f2d74b506db32e4))
* 가사 번역을 줄 ID 형식으로 전환하고 응답 정합성 검증 ([56248b0](https://github.com/oneulddu/vitrine/commit/56248b069c82fabaf76033c3f7bff0258dc4bfef))
* 가사 스타일과 셰이더 룩을 Workshop·가사 페이지·플레이어 메뉴에서 선택 ([d6ca578](https://github.com/oneulddu/vitrine/commit/d6ca578b9aa44b5fa262ed140cb6b8eb634a7fd0))
* 가사 원문·발음·번역별 크기·굵기·밝기 설정 추가 ([0e293bd](https://github.com/oneulddu/vitrine/commit/0e293bde49312871e93f487ad0a1d86bbad9c2af))
* 설정 검색에서 한글 초성으로 항목 찾기 ([4f18cda](https://github.com/oneulddu/vitrine/commit/4f18cdafc0b8516676efc349bcea5fb50bf3c45e))
* 설정에 새 기능 표시와 그림으로 고르는 앱 아이콘 추가 ([328f7ca](https://github.com/oneulddu/vitrine/commit/328f7ca64e1e24d3f58e5ea71bd047644ad0a835))
* 앨범 표지를 전체 화면으로 보고 트랙별 재생 횟수 표시 ([4331fa9](https://github.com/oneulddu/vitrine/commit/4331fa9114d227124b5ea27f1eb28963a6512116))
* 청취 통계를 주·월·연 단위로 넘겨 보고 연속 기록을 카드로 표시 ([05b8aa8](https://github.com/oneulddu/vitrine/commit/05b8aa8a189f8545e54c111b81060dea7bf9906c))
* 키체인 비우기, 기기 내 번역기 스위치, 원문 반복 번역 숨기기 ([93a4f6c](https://github.com/oneulddu/vitrine/commit/93a4f6c961e73280a49bd7c3058ab707c1707093))
* 플레이어 배경에 가사를 그리는 비주얼라이저 스타일 추가 ([accf6b3](https://github.com/oneulddu/vitrine/commit/accf6b3f97a38d721d9c6caec61663298840c6e3))
* 플레이어 버튼·재생 시간·트랙 행·미니 플레이어에 Music 앱식 터치 반응 추가 ([0d8d72d](https://github.com/oneulddu/vitrine/commit/0d8d72df530c3a7e50cf624c2ba0bad5f5703c27))
* 플레이어에 Music 앱식 상단 손잡이·커버 아래 가사 한 줄·다음 재생 목록 추가 ([2771002](https://github.com/oneulddu/vitrine/commit/2771002b540daefb01ec34a9090f111573b98126))
* 화면 녹화를 붙여 문제를 신고하고 내 신고를 다시 열어 덧붙이기 ([9487dae](https://github.com/oneulddu/vitrine/commit/9487dae13ea7251f98ffcaeb3253f5734658466c))


### Fixes

* a held word's glow in the redesigned lyrics is no longer cut at the word's edge once it is sung ([1115fff](https://github.com/oneulddu/vitrine/commit/1115fff859a37374e0a2da784412f8522a8a0061))
* a hostile or unusual Lyricsfile no longer crashes Spotify or loses its word timing ([cb17b35](https://github.com/oneulddu/vitrine/commit/cb17b35734a0761e1706e446a4fcdf77ab44d01b))
* a lyrics source picked as "Not synced" stays picked ([c2f2707](https://github.com/oneulddu/vitrine/commit/c2f27071acf372d52b599eda4cb4181332e5bce5))
* a lyrics source picked while the song's walk runs stays picked ([a8096eb](https://github.com/oneulddu/vitrine/commit/a8096eb68a64d11ac62df0f1ca94632b3317dc01))
* a Lyricsfile nested past 16 levels or over 256 KB is refused before it is parsed ([875cb27](https://github.com/oneulddu/vitrine/commit/875cb27d1c5f6d90a1a7ffad0a453375b48be27f))
* a Lyricsfile whose end_ms is null keeps its word timing ([374be33](https://github.com/oneulddu/vitrine/commit/374be33c9afced650d756dae3ce70eb18156a15b))
* a null "instrumental" in a Genius reply does not crash the song match ([84b1a78](https://github.com/oneulddu/vitrine/commit/84b1a78e800a84380fad558ba27ea93e9ffdeefb))
* a walk preferring word timing logs once that it asks on ([1e3f9b9](https://github.com/oneulddu/vitrine/commit/1e3f9b928c1b8482c8325c1ac13dd21d876c60ef))
* a walk run while the picked source's request failed answers as the order's ([3e35729](https://github.com/oneulddu/vitrine/commit/3e35729efa173028bf8e96540643e3b52027445d))
* an LRCLIB record's words count only once its Lyricsfile reads ([b609e25](https://github.com/oneulddu/vitrine/commit/b609e25ef67547f057c2a828686a28c84ff782ca))
* Apple Music's animated cover keeps its shape in the redesigned player ([#57](https://github.com/oneulddu/vitrine/issues/57), [#40](https://github.com/oneulddu/vitrine/issues/40)) ([aca00b6](https://github.com/oneulddu/vitrine/commit/aca00b60ceea730852ff005e5014e708355bebee))
* Automatic keeps lines for at most 40 picked songs ([e57c352](https://github.com/oneulddu/vitrine/commit/e57c35246816984f26670fcf489b504a3745039b))
* Automatic puts back what the track showed before its pick, or asks again ([7ca0e1c](https://github.com/oneulddu/vitrine/commit/7ca0e1c55fb9ba5703e9b025dd7f547a880e9abe))
* Follow the cover repaints shuffle and repeat on the next cover ([4ad0f0d](https://github.com/oneulddu/vitrine/commit/4ad0f0de7c389bc773d3da2277a2f75d5ea72a00))
* Genius is not asked for a track Spotify has its own lyrics for ([e496a7d](https://github.com/oneulddu/vitrine/commit/e496a7dcc682d051c32b7fc884cb68ebcb908e83))
* Genius is not asked once another source has lyrics ([a5b488b](https://github.com/oneulddu/vitrine/commit/a5b488bdece70247c91c509c799e17e1dc8bbd7b))
* Genius picked from the player's ⋯ is asked for a track Spotify has lyrics for ([6ba5614](https://github.com/oneulddu/vitrine/commit/6ba5614a76d89fe1e4763ca63340c455c1cf45a3))
* LRCLIB reads a Lyricsfile off the main queue ([38d412b](https://github.com/oneulddu/vitrine/commit/38d412bb09be8346c8aa367162e690142acb54a2))
* LRCLIB reads a Lyricsfile only when the record says it times words ([ba2d8d2](https://github.com/oneulddu/vitrine/commit/ba2d8d2239212f339a1d0125e8c2e32ae8b12fa9))
* LRCLIB's search answers only with a record that is the track ([dc3d67c](https://github.com/oneulddu/vitrine/commit/dc3d67c1e6ec6182a5d7af23278ddb0e0fce4f38))
* LRCLIB's search keeps a record whose artists are joined by a word ([82c07ef](https://github.com/oneulddu/vitrine/commit/82c07efa1517bc382124637330707d7e50cee7f8))
* LRCLIB's search no longer crashes on a null LRC when the track's length is unknown ([d702d4e](https://github.com/oneulddu/vitrine/commit/d702d4e37d70ec6ff7ffd2b31c513e2e6f7cb658))
* Lyrics Source opens a panel that lists each source as it answers ([ca25ffd](https://github.com/oneulddu/vitrine/commit/ca25ffdce7c8e9456cdb6d3e6605ee3f8da301a2))
* NetEase, KuGou and Musixmatch no longer end a joined word before its pieces are sung ([a2dffdf](https://github.com/oneulddu/vitrine/commit/a2dffdfc60b5ea4c047658aa130a01f404f68b80))
* Sing이 원곡 보컬 대신 작은 음량으로 시작 ([d99aff1](https://github.com/oneulddu/vitrine/commit/d99aff14f5af0d15533b6a13d22daf3d7b18fa68))
* Spotify's own lyrics count again for a track whose picked source did not answer ([02a8de0](https://github.com/oneulddu/vitrine/commit/02a8de0def3059102b3f76502bcc6f3b1584ce6d))
* the Genius match keeps a lead named before "feat." and skips titles with no words ([944030e](https://github.com/oneulddu/vitrine/commit/944030e7e9cd7a6485de008af541cfe3fb698ffd))
* the genius-lyrics and lyrics harnesses link with the Genius match ([7763999](https://github.com/oneulddu/vitrine/commit/7763999dfdc58a0e052a85d20e3c5c8fb1087fe5))
* the lyrics harness links with the source pick ([5dbc6bf](https://github.com/oneulddu/vitrine/commit/5dbc6bff3a533a51715e83e42aafc560644b6b29))
* the lyrics harness runs the Gemini item through its handler ([56b746d](https://github.com/oneulddu/vitrine/commit/56b746d5bd667ababd47a123dd4579cbb2c51252))
* the lyrics source menu asks again after a failed request ([3a3bfc6](https://github.com/oneulddu/vitrine/commit/3a3bfc6f8469f2f3284dade6d24ec82c6c5588f9))
* the lyrics source menu goes back to Automatic when the picked source has nothing ([b3ec3d0](https://github.com/oneulddu/vitrine/commit/b3ec3d0b10f77613ccbcf4556b24aa8cf912a7ca))
* the Lyrics Source submenu lists the sources at once and fits without scrolling ([ae2f6ea](https://github.com/oneulddu/vitrine/commit/ae2f6ea1f4f5d8ad6e1a90cf01de0dbcf4cddd8b))
* the now playing bar in the tab bar's row lets touches on its old place through to the page ([cfc9710](https://github.com/oneulddu/vitrine/commit/cfc9710dee7358b5f873208de315309000c3ace6))
* the player's foot takes black when the poster's last rows do not draw ([1fdb3d9](https://github.com/oneulddu/vitrine/commit/1fdb3d9c0f5ffd1e807d7967d78128b5df76b5a8))
* the redesigned player's footer glyphs take taps over their whole height ([9cd3df4](https://github.com/oneulddu/vitrine/commit/9cd3df42e8a74bdaead460373d984ebe58cfd5e7))
* the redesigned player's volume slider takes the progress bar's thumbless style ([06c161a](https://github.com/oneulddu/vitrine/commit/06c161adca0b144b4144888d67ea3faca8899682))
* the volume slider keeps its thumbless style when MPVolumeView makes a new slider ([9a17156](https://github.com/oneulddu/vitrine/commit/9a17156252f38d0cdf6a998bf2406fd5f32d2530))
* the volume slider's speaker glyphs line up with its track ([#86](https://github.com/oneulddu/vitrine/issues/86)) ([9b7f51f](https://github.com/oneulddu/vitrine/commit/9b7f51f7990b1a96d8d719979d36343dbe80bdaf))
* 가사 소스 선택과 자동 전환이 이전 응답에 덮이지 않게 수정 ([6be1a5f](https://github.com/oneulddu/vitrine/commit/6be1a5f26dca80387f74394a6cd8804583daba0f))
* 가사가 열려 있는 동안 화면이 꺼지지 않도록 기본값 변경 ([f61f91b](https://github.com/oneulddu/vitrine/commit/f61f91b90ba6ef9f6b99f07207a38e6b31cdd94f))
* 업스트림 가사 소스 반영 후 빌드·하네스 정리 ([6966a73](https://github.com/oneulddu/vitrine/commit/6966a732ca382ab0dfa758461e967910b513201f))
* 업스트림 가사 소스 선택·탭 분리 목록 한국어 문자열 추가 ([a2c4435](https://github.com/oneulddu/vitrine/commit/a2c4435ad9ddd6391a06c5e6813c40963572b3e0))
* 잠금화면과 PiP 표지 로딩 실패를 한 번 재시도 ([2b6e00e](https://github.com/oneulddu/vitrine/commit/2b6e00e7766cd1c786ecc5cb31d0d41d998472e3))
* 표지를 기다리는 시간을 줄여 페이지를 더 빨리 표시 ([1a51cd2](https://github.com/oneulddu/vitrine/commit/1a51cd2349d211b7facf61fe523f098d306d1208))

## [1.0.0-beta.20](https://github.com/oneulddu/vitrine/compare/v1.0.0-beta.19...v1.0.0-beta.20) (2026-10-22)


### Features

* PiP 번역과 글꼴 설정을 추가하고 이동 동작 개선 ([49a1ad1](https://github.com/oneulddu/vitrine/commit/49a1ad1e7d688f871b7693ae4ae166b35e9b11a9))


### Fixes

* Tailscale AI 연결 정책과 오류 진단 보완 ([7468c66](https://github.com/oneulddu/vitrine/commit/7468c66718bf7d4a28ca8e815700d2c9a2c1be68))
* 잠금화면 표지 자리표시자와 늦은 갱신 수정 ([76f221d](https://github.com/oneulddu/vitrine/commit/76f221d08fd85fbd6dbe1694a6dc08ebf7ccd3e9))

## [1.0.0-beta.19](https://github.com/oneulddu/vitrine/compare/v1.0.0-beta.18...v1.0.0-beta.19) (2026-10-22)


### Features

* 선택한 곡 다운로드와 자동 좋아요 옵션 추가 ([38da0c5](https://github.com/oneulddu/vitrine/commit/38da0c533c6befe86381cb2d6adbc62b21d5ba65))
* 잠금화면 아트워크 안정화와 가사 배경 및 PiP 메뉴 개선 ([0798ef4](https://github.com/oneulddu/vitrine/commit/0798ef49f27128b304883f7eeb689bba56285ca0))

## [1.0.0-beta.18](https://github.com/oneulddu/vitrine/compare/v1.0.0-beta.17...v1.0.0-beta.18) (2026-10-21)


### Features

* Pixie 다운로드 매니저와 한국어 현지화 통합 ([d987209](https://github.com/oneulddu/vitrine/commit/d9872092acaef184415a55a094560a5d1fc6cf90))

## [1.0.0-beta.17](https://github.com/oneulddu/vitrine/compare/v1.0.0-beta.16...v1.0.0-beta.17) (2026-10-20)


### Features

* Mod Settings에 설정 검색 추가 ([3f527a9](https://github.com/oneulddu/vitrine/commit/3f527a93ae2d07b0a5c9f4b8332c8371af530471))
* PiP 가사 첫 버전 추가 ([ac2f9e1](https://github.com/oneulddu/vitrine/commit/ac2f9e1a28c52a40f79b251e5013c4b52997a281))
* PiP 가사 프레임에 최소 글자 크기와 말줄임, PNG 확인 명령 추가 ([004150d](https://github.com/oneulddu/vitrine/commit/004150d5aeb7d9c1e5511bcb15959c1a26f736ae))
* 오프라인 감상용 가사 저장 추가 ([9b9ec1c](https://github.com/oneulddu/vitrine/commit/9b9ec1c936a87affad8c35b09876a445d3f796e5))
* 잠금화면 가사 번역 표시와 자동 번역 추가 ([81f573b](https://github.com/oneulddu/vitrine/commit/81f573ba1cab3bf09fba73da643f47fda9302704))
* 커버 안 정사각형 애니메이션과 검정·내 사진 플레이어 배경 추가 ([5983a34](https://github.com/oneulddu/vitrine/commit/5983a34974eee30318851eb9f738f0b92a598879))


### Fixes

* PiP 가사 건너뛰기 완료 시점과 간주 표시 수정 ([0a1117e](https://github.com/oneulddu/vitrine/commit/0a1117ed68529ce3e5b88c3d22f2d69f9207989f))
* PiP 시작 시 첫 프레임을 다시 시도 ([77baa0e](https://github.com/oneulddu/vitrine/commit/77baa0eaddd5c59a942444a45c5d7d18a7f1df86))
* 백그라운드 디스플레이 링크와 NetEase 응답 크래시, 세션·옵저버 누수 수정 ([d0be8f3](https://github.com/oneulddu/vitrine/commit/d0be8f3520d17895171aacf76278c41605d5afba))


### Performance

* 메인 스레드 plist 쓰기와 반복 설정 읽기, 정규식·규칙 재생성 줄이기 ([86f6ad1](https://github.com/oneulddu/vitrine/commit/86f6ad13af2555ae144be8764049a1ee062f9277))
* 일시정지 중 가사 화면 갱신 빈도 낮추기 ([5a53f18](https://github.com/oneulddu/vitrine/commit/5a53f18f5171c41fbcfd28ad06e41f770894c67c))

## [1.0.0-beta.16](https://github.com/oneulddu/vitrine/compare/v1.0.0-beta.15...v1.0.0-beta.16) (2026-10-17)


### Features

* AI 번역 서비스별 설정 페이지와 모델 목록 선택 추가 ([b8a09b0](https://github.com/oneulddu/vitrine/commit/b8a09b0bcfc79411c9a7b035f4a64622933a287c))
* Mod Settings 구성과 안내 문구 정리 ([ce963bb](https://github.com/oneulddu/vitrine/commit/ce963bb5837e027f77f468797e35cb3dbb811ca5))
* 가사 제공자 묻는 방식 선택과 동시 요청 추가 ([74772b5](https://github.com/oneulddu/vitrine/commit/74772b564e2cf9a310c506f0fc2b34a3f57fe2f2))

## [1.0.0-beta.15](https://github.com/oneulddu/vitrine/compare/v1.0.0-beta.14...v1.0.0-beta.15) (2026-10-16)


### Features

* AI DJ player in the redesign ([#36](https://github.com/oneulddu/vitrine/issues/36)) ([7c3067f](https://github.com/oneulddu/vitrine/commit/7c3067f65b8b11f56fcf4a0e12f3a70b8f0a9947))
* the landscape lyrics stay up for a song without lines, with its cover at the screen's height ([8797991](https://github.com/oneulddu/vitrine/commit/8797991c8a03af612cb693ccfbac3c3a8432a492))
* 가사 자동 번역과 번역 서비스 우선순위 추가 ([43e1459](https://github.com/oneulddu/vitrine/commit/43e145998d59569d5b1c545b7c784712c06ebb0b))
* 가사 출처·번역·싱크·수동 검색을 추가 ([4d03bbb](https://github.com/oneulddu/vitrine/commit/4d03bbb2985b8213c9f59e07667f532f3bf5b2db))
* 번역 진행 상태와 재시도 및 연결 확인 추가 ([e4cccb8](https://github.com/oneulddu/vitrine/commit/e4cccb80f392d52e20ffb7523070ab7a09b6698b))
* 오디오 프리셋 파일 공유와 무료 서체 다운로드를 추가 ([7637284](https://github.com/oneulddu/vitrine/commit/763728426d2d1bf97f38b7f6271dcbf0d131c432))
* 자동 번역과 가사 제어 사용성 개선 ([7f7a4bf](https://github.com/oneulddu/vitrine/commit/7f7a4bf9bfb18f5e5e2250aa730257e1f9b5ab43))
* 자동 번역과 가사 제어 사용성 개선 ([7f7a4bf](https://github.com/oneulddu/vitrine/commit/7f7a4bf9bfb18f5e5e2250aa730257e1f9b5ab43))
* 키 없이 쓰는 Bing 번역을 가사 번역에 추가 ([a682daa](https://github.com/oneulddu/vitrine/commit/a682daa3b0bee5c8c2a6f2f0f0552c4f0376902b))
* 플레이어 Fluid 배경에 GPU로 그리는 스무스 스타일을 추가 ([e530432](https://github.com/oneulddu/vitrine/commit/e530432ff50cf2d9d503ea47221b3f39a5c0825a))
* 후리가나, 곡 언어별 규칙, AI 발음·맥락 설명을 추가 ([152b672](https://github.com/oneulddu/vitrine/commit/152b672fa3aef6e3202a4c4231c903e73ef37003))


### Fixes

* 가사 소스와 제목 번역 및 AI 결과 갱신 오류 수정 ([e1ea293](https://github.com/oneulddu/vitrine/commit/e1ea29326129f612d86166432d08e13843928785))
* 감상 기록 내보내기 제한 오류를 현지화 ([6b75ecf](https://github.com/oneulddu/vitrine/commit/6b75ecf04ec00be7670611f3fdf09045daf89d77))
* 번역 서비스 전환과 곡별 번역 삭제를 지원 ([f97ddbc](https://github.com/oneulddu/vitrine/commit/f97ddbc30484f87659b5d0a871a11a8fada4e461))
* 테일스케일 HTTP 번역 서버 주소를 허용 ([0c76461](https://github.com/oneulddu/vitrine/commit/0c76461c06e4c7734cda991df001af60c37cdd5d))

## [1.0.0-beta.14](https://github.com/oneulddu/vitrine/compare/v1.0.0-beta.13...v1.0.0-beta.14) (2026-10-14)


### Features

* a headphone correction can follow its output ([9ca3200](https://github.com/oneulddu/vitrine/commit/9ca3200e55f4062d21251a36b8f02a44460e78cd))
* a held word's letters rise in a wave in the redesign's lyrics ([5294cb4](https://github.com/oneulddu/vitrine/commit/5294cb414f7d0ba71f6441d9bded79839eb27b53))
* a Reverb slider joins speed and pitch in the player's ⋯ menu ([5816a93](https://github.com/oneulddu/vitrine/commit/5816a9323acbb98beef72965c676d14bf7d4f1b1))
* a setting that waits on a switch stays grayed out under it, and a tap on it nudges the switch ([145f6fd](https://github.com/oneulddu/vitrine/commit/145f6fd3d6343e78fe5051d204d1a000c904b177))
* a swiped close of the redesigned player also finishes faster ([210dc7e](https://github.com/oneulddu/vitrine/commit/210dc7e7e6faf42ec2701a4dab7067e7453476d4))
* a tab you added lights up on the glass bar while its page is up, and a second tap goes back to it ([f9bf609](https://github.com/oneulddu/vitrine/commit/f9bf6098ca5688576cd10b992a22eb33448fd2ef))
* a tap around the redesigned player's progress bar seeks the way a drag does ([43182d6](https://github.com/oneulddu/vitrine/commit/43182d620f7b02a9f6c4538c6ac01b7ad4a487c0))
* a Visualizer background draws the song as calm hills behind the player ([0c08884](https://github.com/oneulddu/vitrine/commit/0c08884f98220eda6140ed8ba63194f28450092a))
* a What's new sheet on the first launch after an update, and again from the Mod page ([c21cbcc](https://github.com/oneulddu/vitrine/commit/c21cbcc6dd0cecfda462f7dad3c1590537fbde5e))
* Accent color offers a preset menu and a saved custom color ([d36d7c6](https://github.com/oneulddu/vitrine/commit/d36d7c63e37d74e25627129e26cc6858b71fbb97))
* Accent color offers Apple Music red under either look ([ab7796c](https://github.com/oneulddu/vitrine/commit/ab7796c7756f092276af20ec9d0dea1f53be4cb3))
* Add a tab opens a sheet with a name, link and icon picker ([8c8a08e](https://github.com/oneulddu/vitrine/commit/8c8a08e245f8ed6ac4baac3668f14416a04d5144))
* AirPods gestures get a Chime on activation switch and Apple's names ([3f9d5b5](https://github.com/oneulddu/vitrine/commit/3f9d5b55840ae2d64c83903ed5f97e22cca30a62))
* AirPods gestures learn your nod and shake to like or skip ([00f37f5](https://github.com/oneulddu/vitrine/commit/00f37f5c3c64424c4fd6db93f3c6fbd68505a8ef))
* AirPods gestures teach each selected action with a live head preview ([2158656](https://github.com/oneulddu/vitrine/commit/21586567e05fda99d2c169810c7552ac0737155b))
* Albums & artists has a switch for each section the redesign hides on album and artist pages ([1919208](https://github.com/oneulddu/vitrine/commit/191920801da080e606e9ed05617bd6642d817d50))
* Albums & artists offers cover, logo and download options ([5e3151b](https://github.com/oneulddu/vitrine/commit/5e3151bb9723c325842120a5b7c2b4d789373cf2))
* an album's track rows drop the artist line that repeats the album's ([7f6ed3d](https://github.com/oneulddu/vitrine/commit/7f6ed3de7ce20bd67221439f0c097e36e4e2492c))
* an untested option keeps Spotify's Apple Watch app in the build ([9becfa3](https://github.com/oneulddu/vitrine/commit/9becfa31f43dbaf1b14f6701a8ed7d7b11cf862a))
* Animated artwork blends into the field and switches from the more menu ([d44e3fd](https://github.com/oneulddu/vitrine/commit/d44e3fda83c44d151b5825c082eaa6be1dbdb835))
* animated artwork has an ordered list of sources, like the lyrics ([fa58ad4](https://github.com/oneulddu/vitrine/commit/fa58ad499f1fded810723feca095ceb90a03c729))
* animated player artwork follows playback and gives way to Spotify's video ([a2b6293](https://github.com/oneulddu/vitrine/commit/a2b62937d2946d920fcdbd71287a4d310d2005e9))
* Appearance is a page of its own ([a08a787](https://github.com/oneulddu/vitrine/commit/a08a787287b48c39c6cf877de2da1ed35154c7a1))
* Appearance lets you choose the app icon from a menu ([72dddcc](https://github.com/oneulddu/vitrine/commit/72dddccb64d322f7cf195128a938476505dc3d00))
* Apple Intelligence translates each batch knowing the lines before it ([eef2591](https://github.com/oneulddu/vitrine/commit/eef25912738fe2f47f1589686701816a5cc8f06c))
* Audio effects has presets and AutoEq headphone corrections ([f1cc608](https://github.com/oneulddu/vitrine/commit/f1cc608346f146f805aa2177f93d9d77954b219b))
* AutoMix blends songs with Spotify's own Automix and crossfade ([#41](https://github.com/oneulddu/vitrine/issues/41)) ([be40239](https://github.com/oneulddu/vitrine/commit/be40239e481477a81d3ff140470572ebc4ca088e))
* below iOS 26 the Lock screen page says that Full-screen artwork needs iOS 26 ([7984aef](https://github.com/oneulddu/vitrine/commit/7984aef472b3397c39843f96c5e65c6d133b0399))
* BiniLyrics finds the exact recording by its ISRC ([15a36f8](https://github.com/oneulddu/vitrine/commit/15a36f8ee1712fd253cde7a117af5bf891a958b9))
* Workshop, Visualizer and Listening stats gain local features and optimizations ([4c004f3](https://github.com/oneulddu/vitrine/commit/4c004f3cb28e8e171d0ea117b172676bee65034b))
* Connect finds speakers on the Wi-Fi without the multicast entitlement ([e6de8df](https://github.com/oneulddu/vitrine/commit/e6de8df1fc31fd92714b4257823fe8c059db201f))
* Control Center and lock screen controls run Like, Karaoke and the timer ([a6ae152](https://github.com/oneulddu/vitrine/commit/a6ae15204594d5899ed66300a9effa123de1d33b))
* Edit info changes a local file's title, artist, album and cover ([d9d6e0f](https://github.com/oneulddu/vitrine/commit/d9d6e0f3add0c216b180fa55d3533e6e52e24aa5))
* every lyrics source is on by default, in a set order ([8c727dd](https://github.com/oneulddu/vitrine/commit/8c727ddd62d8b24406ab53808d0106a032e80547))
* Fluid artwork gets Speed, Warp, Blur, Saturation and Brightness sliders ([4e00fd0](https://github.com/oneulddu/vitrine/commit/4e00fd025a5f4c4be889d5eb4ac7f9d253ca6eb3))
* Follow the cover paints the player's lit controls in the cover's color ([345b6ae](https://github.com/oneulddu/vitrine/commit/345b6aec078c5c7d7d020f15f0b38a3d109712c6))
* Font imports a custom font file from Files ([2472954](https://github.com/oneulddu/vitrine/commit/2472954dbf08aada1ab4a9c045c0790365cf973c))
* Font offers iOS families and imports a whole family from Files ([1ee10bf](https://github.com/oneulddu/vitrine/commit/1ee10bf5dd72a22eff92a844fb37940a9f01ce7e))
* Hide controls automatically leaves only the lyrics ([e145ea5](https://github.com/oneulddu/vitrine/commit/e145ea5e8ba12aea2f8186d262b962c185dfa5b7))
* holding either side of the cover plays faster until your finger lifts ([9e62178](https://github.com/oneulddu/vitrine/commit/9e62178d71f20b2e2df3467f05033155e8b97663))
* import LRC files for local and Spotify tracks under either look ([82cd8d1](https://github.com/oneulddu/vitrine/commit/82cd8d1e26899ed485b87a5ba8304c7dda622a15))
* Import reads settings exported by the earlier tweak under their own names ([d76eec6](https://github.com/oneulddu/vitrine/commit/d76eec66491e1970563faee8bd3a6521048afff6))
* iOS Music Haptics keeps playing in the background and on the lock screen ([7991028](https://github.com/oneulddu/vitrine/commit/79910289e0c4c0f14500ab091cc108807360b00c))
* K-pop with a verse in Korean gets the translate menu, and any song can ([a74efe4](https://github.com/oneulddu/vitrine/commit/a74efe48e2d09094ccd5b4d85b361da2203fcedb))
* Karaoke can ignore memory warnings ([e471bac](https://github.com/oneulddu/vitrine/commit/e471bac2ac6ab41ec44125eefda0d50599daf196))
* Karaoke can use a light voice model for older iPhones ([a663fcf](https://github.com/oneulddu/vitrine/commit/a663fcf8389677abc4e4a5c32361f498ed2071f8))
* Karaoke prepares the Neural Engine in the background after an update ([e6d9dc4](https://github.com/oneulddu/vitrine/commit/e6d9dc410aa0c8b7e69ede09ef03e4bc9bf427a8))
* Karaoke runs on any iPhone with iOS 18 that has enough free memory when the model loads ([37abd95](https://github.com/oneulddu/vitrine/commit/37abd95adfff6c720a1c3fab7ffc5313565abf05))
* Karaoke turns a song's vocals down from the lyrics or its own page ([f2b936d](https://github.com/oneulddu/vitrine/commit/f2b936d529865ad9574cfa79823f0d82d7bb8a04))
* Karaoke uses one voice model on the Neural Engine and CPU ([b8a50bb](https://github.com/oneulddu/vitrine/commit/b8a50bb8e3d80e8b177fb91832c82dc84ed1ed6a))
* Karaoke's settings can hide the mic on the lyrics ([b424aa6](https://github.com/oneulddu/vitrine/commit/b424aa642de5470da030638358fa4929ce953f5c))
* Karaoke's status says if it runs on the Neural Engine or the CPU ([c265e82](https://github.com/oneulddu/vitrine/commit/c265e82d25e82eff801faf60d3699f5c2dc29d05))
* links you copy or share lose Spotify's tracking ([300c260](https://github.com/oneulddu/vitrine/commit/300c260986794c14e5d2feb0e5623a1f67e17a04))
* Listening stats shows your top tracks, artists and albums over time ([2db666e](https://github.com/oneulddu/vitrine/commit/2db666e274c65248229aaf89047ad38202bb3dcb))
* Live Activity has a small layout on Apple Watch and CarPlay from iOS 18 ([b302e22](https://github.com/oneulddu/vitrine/commit/b302e22f21036c4b45ad5af8cd495c2a882f535e))
* local files get lyrics in the redesigned player ([6ef6b05](https://github.com/oneulddu/vitrine/commit/6ef6b054f64cd1171ef8850a93a9ad1a5efdb70d))
* Lossless files plays your own FLACs in place of Spotify's stream ([6db05b2](https://github.com/oneulddu/vitrine/commit/6db05b212213137344f88f4ea5dc243fd941d73d))
* Lyrics for every track is on by default ([f4fe287](https://github.com/oneulddu/vitrine/commit/f4fe287559a868b4d004eb5042e2054a57a1b4dd))
* lyrics take Musixmatch's community translations, whichever source the lines came from ([88e885b](https://github.com/oneulddu/vitrine/commit/88e885bd1b20cb2e8309d73e1438e962e2954b34))
* Lyrics Timing delays lines for Bluetooth headphones ([c8f92cb](https://github.com/oneulddu/vitrine/commit/c8f92cb5004b2a00e1002a6002a2c19e70b20e8f))
* lyrics translate into any language with your own Gemini key ([3655791](https://github.com/oneulddu/vitrine/commit/3655791803e0a02c4dbcee15a5d3ec5e397ebf28))
* lyrics translate on the iPhone, with Apple's Translate or Apple Intelligence ([86065ee](https://github.com/oneulddu/vitrine/commit/86065ee4c13981178f67149c6c5a8ce598057c1f))
* Mod Settings groups its rows by purpose with Redesigned UI first ([4bc6e4b](https://github.com/oneulddu/vitrine/commit/4bc6e4b6b3e590b0f7f13287b21c371b5160910a))
* Mod Settings lays its pages out in cards like system Settings ([bd6e585](https://github.com/oneulddu/vitrine/commit/bd6e585abc937896e6e6bcf680d6f90ec141bca6))
* Mod Settings says until when the install is signed ([8ca06b9](https://github.com/oneulddu/vitrine/commit/8ca06b958d34471b1916bffcc6d5d68c20fe445a))
* Mod Settings warns about another tweak or an incompatible Spotify version ([bf22f0f](https://github.com/oneulddu/vitrine/commit/bf22f0f3a360ec642c58fbd3b37caa0fc3a3b597))
* Mod Settings' main page has new groups and icons ([31db7ae](https://github.com/oneulddu/vitrine/commit/31db7aedc342899697ae8946d5ce5550831aaf9c))
* Mod Settings와 설정 화면에 한국어 현지화를 추가 ([24a6c06](https://github.com/oneulddu/vitrine/commit/24a6c06c016396fa4527eac76fa3a019277f97cb))
* Music Haptics and In the Background are separate switches with setup guidance ([a32da48](https://github.com/oneulddu/vitrine/commit/a32da48826a13d21e60bd9b0eef801a6be3a198e))
* Music Haptics plays generated taps and iOS's exact recording ([abcbaed](https://github.com/oneulddu/vitrine/commit/abcbaed93889910cab4ed8a9f388843118c49645))
* one font applies throughout the app under either look ([b006850](https://github.com/oneulddu/vitrine/commit/b006850848d4532bfddffc97b3c21cc9282763ac))
* Pitch follows speed plays a song faster and higher together ([5c6d4c9](https://github.com/oneulddu/vitrine/commit/5c6d4c9246a5cf439234d58e55673fd036c5ce36))
* Plain checkmark shows a saved song's tick without its circle ([873a4e4](https://github.com/oneulddu/vitrine/commit/873a4e4fdbb883a7cd9a784cb5c42025ec8c5b8b))
* QQ Music and KuGou provide lyrics for Chinese and other Asian songs ([5cee1d6](https://github.com/oneulddu/vitrine/commit/5cee1d6f7ef9ff6b77269e34f973c1ad5ea1dc17))
* Romanized lyrics shows lines in other alphabets again in Latin letters ([079dccf](https://github.com/oneulddu/vitrine/commit/079dccf56f5a07e227572bec0b0d54d99dffa7f4))
* save on someone else's playlist turns into download once it is saved ([aef453e](https://github.com/oneulddu/vitrine/commit/aef453e8424b68ad7d43421d465d74c60c07c98c))
* Share diagnostics, and the ad counts say what each hook checked ([bad3c46](https://github.com/oneulddu/vitrine/commit/bad3c4610a37145b32a37c8e4774e93c4b2261b5))
* Siri, Shortcuts and the Action button run Like, Karaoke and playback ([3cfbd33](https://github.com/oneulddu/vitrine/commit/3cfbd33de37fddd05f0814e386214cdce0e720c6))
* Spatial voice has Distance, Room, Back in front and Instruments width ([f2330a0](https://github.com/oneulddu/vitrine/commit/f2330a0a2d2b549e104c1c0444f89881ffec6cdd))
* Spatial voice keeps the singer in front as your head turns ([0ba2d5d](https://github.com/oneulddu/vitrine/commit/0ba2d5d3ea5fa6177840ab01e3332582b9ae074b))
* Spicy Lyrics returns timed lines and translations with your own key ([6bd497d](https://github.com/oneulddu/vitrine/commit/6bd497dfa5b6a62e408a0568d6f80e78ccdc1807))
* Spicy Lyrics supports publishable keys, pronunciations and linked credits ([67f7431](https://github.com/oneulddu/vitrine/commit/67f74313c165009aa089bf2c4e990c61a189d3cd))
* Split tabs sets chosen tabs apart at the right end of the bar ([06d5f8b](https://github.com/oneulddu/vitrine/commit/06d5f8b9402f41fbdc84190834d832095b6f7d07))
* Spotify 9.1.88 is supported, and 9.1.90 likely works ([f1fb6f7](https://github.com/oneulddu/vitrine/commit/f1fb6f7798d920135f4a5456cd1e2e023c6fb7c0))
* Spotify 9.1.88 likely works, and its glass switch is pinned to the default ([f2fb18c](https://github.com/oneulddu/vitrine/commit/f2fb18ccf21d22b51e3cb042a4d31d6bc8e066c1))
* Spotify 9.1.90 is supported ([9c73973](https://github.com/oneulddu/vitrine/commit/9c7397316b1b9e98518fb03b2b4cec37170681bc))
* Spotify's own sleep timer follows the fade-out choice ([f28d381](https://github.com/oneulddu/vitrine/commit/f28d3817c9826c9718364a0508b39be0f4e9b48d))
* Spotify's sound can be turned down by a gain of the mod's own ([c53ee7c](https://github.com/oneulddu/vitrine/commit/c53ee7c50f754d3268ca79000992755c81a53aa2))
* Switch to video can be hidden from the player, under either look ([3b39089](https://github.com/oneulddu/vitrine/commit/3b390896e602e276bcb3be9eb2cff55b2a98733d))
* the ad, upsell and Premium switches return with their license credit ([d8553be](https://github.com/oneulddu/vitrine/commit/d8553beaccc7f9b2f58689053b75d33ef8533956))
* the glass welcome tour offers the redesign below iOS 26 with a warning ([21d433d](https://github.com/oneulddu/vitrine/commit/21d433d5f200dbc869ed790cfa8f3437d63f23bb))
* the Karaoke page shows the song, its state and live vocal levels ([3010e92](https://github.com/oneulddu/vitrine/commit/3010e922b7f9e257a02b233b0bd684ede333fd20))
* the links in a Genius line meaning can be tapped ([#31](https://github.com/oneulddu/vitrine/issues/31)) ([39704a2](https://github.com/oneulddu/vitrine/commit/39704a20228752b6583e66552f3c68b659b7d196))
* the Live Activity carries the cover's color, progress and translated lyrics ([c60198e](https://github.com/oneulddu/vitrine/commit/c60198ec755a9bc65fcec7644ef191ff14632f87))
* the Live Activity page shows a preview of the card and has more options ([71c4ac6](https://github.com/oneulddu/vitrine/commit/71c4ac6798dc4cb3aed9b701239bc14a35444b5c))
* the Live Activity shows the cover, and its lyrics get a Translations switch and a Text size of their own ([cee7b96](https://github.com/oneulddu/vitrine/commit/cee7b963d9853b9fbec433019cff271bf0f327b8))
* the lock screen accepts Canvas in its own shape and from later reports ([95ba579](https://github.com/oneulddu/vitrine/commit/95ba579f5a81519836279a134813ac8812f55609))
* the lock screen animates every song even without moving artwork ([90ec0dc](https://github.com/oneulddu/vitrine/commit/90ec0dcc6c99347a555a93cd2c1867d4b9852931))
* the lock screen can show the lyrics over the moving artwork ([1aef54b](https://github.com/oneulddu/vitrine/commit/1aef54bf72e9c11aef477365bb780bbbd840a63d))
* the lock screen lyrics switch is on the Lock screen page too ([7f4a8cf](https://github.com/oneulddu/vitrine/commit/7f4a8cf089c653450b1a711282415f3ee350bc39))
* the lock screen plays Canvas or an animated album cover ([ffe92a9](https://github.com/oneulddu/vitrine/commit/ffe92a948f8ee8a05d93cf00c068477a21c714d6))
* the lock screen shows each lyrics line as still or animated artwork ([cd5b5d9](https://github.com/oneulddu/vitrine/commit/cd5b5d9bd311a2e5e448158c91c96882af23e2ee))
* the lock screen's star switches between moving artwork and lyrics ([720017e](https://github.com/oneulddu/vitrine/commit/720017e5439e97898086945b2244e26f7e042dc6)), closes [#33](https://github.com/oneulddu/vitrine/issues/33)
* the lyric meanings sheet is a card that can be pulled down in landscape lyrics ([1ac0eaf](https://github.com/oneulddu/vitrine/commit/1ac0eaf5fd9dc7afb6c6924d53bdbd244fb4c95e))
* the lyrics credit comes after the last line ([f4e0a1c](https://github.com/oneulddu/vitrine/commit/f4e0a1c9bcc9cf45fa4ea6c827c9b443adc1ec71))
* the Lyrics page previews its styles and opens their sliders in glass ([17e27c3](https://github.com/oneulddu/vitrine/commit/17e27c3ae6dfd317d6e3cc10f7b671bb5368eeb3))
* the mini player shows the title over the artists, as the Music app does ([1457e19](https://github.com/oneulddu/vitrine/commit/1457e19a6250fbf05f3b8a936a0c72be107b0413))
* the Now playing page has the Low Data Mode switch for animated artwork ([678e730](https://github.com/oneulddu/vitrine/commit/678e730e047186cef9ed512d01382944269a0285))
* the owner's and the artist's picture sit beside their names on playlist and album pages ([91a314a](https://github.com/oneulddu/vitrine/commit/91a314a67af40f73c3ea05acc33626ea58dc5310))
* the pages fade to half black under the redesign's tab bar and now playing bar ([0eb5bf1](https://github.com/oneulddu/vitrine/commit/0eb5bf14ebdaeab1a61ab392f6d4c6ce8016866d))
* the Player page previews backgrounds and changes them in one tap ([5fd267c](https://github.com/oneulddu/vitrine/commit/5fd267cd30313cc9c51d65844ed91e83d1c06e3f))
* the Player preview remembers the last song while nothing plays ([044d513](https://github.com/oneulddu/vitrine/commit/044d51369c11a2e5c0268276d958b2d34cbe9732))
* the player's and pinned pages' more button opens the system menu ([8464e29](https://github.com/oneulddu/vitrine/commit/8464e29634b39e3f9e945c89954c7611fcd713fb))
* the player's header buttons wear glass circles that press under a finger ([d5c3067](https://github.com/oneulddu/vitrine/commit/d5c30674768ec35ddcf30267462755eaf59a34cc))
* the player's lyrics turn with the phone onto a landscape screen ([e1c821a](https://github.com/oneulddu/vitrine/commit/e1c821a11e52ddf4c1053cf985251fdbd7fdaaae))
* the redesign's Albums & artists page splits into Albums and Artists ([b46ac4c](https://github.com/oneulddu/vitrine/commit/b46ac4c4a113829b6c32ba92f6b3e1201777ce2c))
* the redesign's Artists page hides Artist pick, Release countdown and About ([0a5e765](https://github.com/oneulddu/vitrine/commit/0a5e765e7fcf884654bc48cfa713ab1ec30f2edc))
* the redesign's mini player can hide its like button ([0c472c4](https://github.com/oneulddu/vitrine/commit/0c472c4558e72cdaa44f2d0b3b2b9b9ab079ef36))
* the redesigned album page plays animated covers ([1bb2e71](https://github.com/oneulddu/vitrine/commit/1bb2e7132ea1eaa33861fe70d9eacdc2f71c7c06))
* the redesigned artist page shows logos from Apple Music ([2e1e252](https://github.com/oneulddu/vitrine/commit/2e1e25242ba46aaa734546ebc213e31002a107b7))
* the redesigned Home gets large cards, tinted shortcuts and its own settings page ([f9f672a](https://github.com/oneulddu/vitrine/commit/f9f672a08729921cdb8948bf2258663c5e3ffb5e))
* the redesigned player also opens for Spotify Free accounts ([01eeba1](https://github.com/oneulddu/vitrine/commit/01eeba1c803c9759647c070fb79749c6ed3333f6))
* the redesigned player collapses into the now playing bar faster ([7a51053](https://github.com/oneulddu/vitrine/commit/7a51053c3edb888cde26fa495edc127ff480b547))
* the redesigned player has a volume slider under its controls ([16bb8aa](https://github.com/oneulddu/vitrine/commit/16bb8aac682d8bed8b8c980c3ce5bbe37bcf2b51))
* the redesigned player offers Fluid and Animated backgrounds ([882765d](https://github.com/oneulddu/vitrine/commit/882765da6bacb77ebc827fb5482321310bc715f0))
* the redesigned player shows the lyrics preview as Spotify's lyrics setting has it ([40c9146](https://github.com/oneulddu/vitrine/commit/40c914663fe32260e386ee335502815bec053e3c))
* the redesigned player's lyrics fill the screen while left alone ([60335bb](https://github.com/oneulddu/vitrine/commit/60335bb9244c58024425d3c036f912b8fa521e13))
* the redesigned playlist, album and artist pages come in whole ([8667f4d](https://github.com/oneulddu/vitrine/commit/8667f4ddc130fd3c5516c92af1cc7a217569823e))
* the sleep timer fades out by your choice and can stop at album end ([32f0f13](https://github.com/oneulddu/vitrine/commit/32f0f13798c738a948bed5a38fa9849554ee0357))
* the sung word glows in the redesign's lyrics, more the longer it is held ([bd38aa8](https://github.com/oneulddu/vitrine/commit/bd38aa8be5094cc0c3a920811e56c24ef7bf98ea))
* the tab bar and now playing card minimize together and return at a tap ([521fa9e](https://github.com/oneulddu/vitrine/commit/521fa9ed72db904ea605222facc44bfb3abb72f4))
* the Tab bar page previews the bar and edits your added tabs ([59b045d](https://github.com/oneulddu/vitrine/commit/59b045d014c826e7f1ac393550546ffc0511cb9e))
* the tour ends with an Easy to miss card ([739d14f](https://github.com/oneulddu/vitrine/commit/739d14f21e0945dbac5fd8f10f2d083c524183cb))
* the tour offers one No ads switch ([02aaada](https://github.com/oneulddu/vitrine/commit/02aaadab9a804c007219baa2a8c88ddc79fbb56a))
* the Visualizer glows in the cover's colors with the kick at its centre ([4c28e09](https://github.com/oneulddu/vitrine/commit/4c28e0978ec94dff97ef1ce87e72e6bbdb1e3fc1))
* Top picks draws Home's first shelf large ([f5ddc29](https://github.com/oneulddu/vitrine/commit/f5ddc29d042c5dda865a4cd84fb037adf814a0a4))
* translations are saved, and Apple Intelligence shows each batch as it comes ([d59b64e](https://github.com/oneulddu/vitrine/commit/d59b64edd0b84a35dafe539472a8c31c899ff300))
* Updates offers Vitrine releases and lets release builds include betas ([b9b1f5f](https://github.com/oneulddu/vitrine/commit/b9b1f5fe3ccadbdcbb8405adeec9e40245ddbea8))
* Vibrations previews each tap on rings that ripple ([32e5e25](https://github.com/oneulddu/vitrine/commit/32e5e25e2e10134132d85bb398a7919391fe5ef3))
* Vitrine has its own app icon ([5d86e6e](https://github.com/oneulddu/vitrine/commit/5d86e6e82a61b6aa8ff83178d483277efd105c02))
* Vitrine offers to delete what the earlier tweak left in Spotify's storage ([c9e0d21](https://github.com/oneulddu/vitrine/commit/c9e0d2113d0f3d880f7b21ec667d3b3fc5bf2bc3))
* Vitrine says when the redesign runs without the IPA's app changes ([bbb9931](https://github.com/oneulddu/vitrine/commit/bbb9931b0d75f4613ec561594d45ae7b7727dd19))


### Fixes

* a local file's own cover replaces the placeholder in the player ([3d55b1b](https://github.com/oneulddu/vitrine/commit/3d55b1b89bae9c2d3d585466d3e64d59dbfcd745))
* a long settings value no longer runs off the left of the screen ([c3b0975](https://github.com/oneulddu/vitrine/commit/c3b097558c561237647ce5f3f33c965a17a71b85))
* a paused cover keeps its size while the redesigned player opens and closes ([c44cb24](https://github.com/oneulddu/vitrine/commit/c44cb24de9ab944245fcf78807b2683fa27c5d7d))
* a redesigned playlist, album or artist page takes the cover's main color ([e0f721e](https://github.com/oneulddu/vitrine/commit/e0f721eaf57c46c45e4960bdb0d6aa4a670e8e43))
* a scrub of the native player's progress bar no longer closes the player ([ec835d3](https://github.com/oneulddu/vitrine/commit/ec835d3ff7a82c6eb725c5ba4d51219f50ff8298))
* a scrub of the redesigned player's progress bar no longer closes the player ([821541b](https://github.com/oneulddu/vitrine/commit/821541b4fec7193cf1d167f3ac93647a55819c6c))
* a settings section whose rows all hide takes its heading and note with it ([1239d0a](https://github.com/oneulddu/vitrine/commit/1239d0ab3fdadec072dc2b390151fd7541665587))
* a stuck Live Activity update no longer freezes the card ([1215958](https://github.com/oneulddu/vitrine/commit/12159583b3098b2dabf3a7ec84d9ab35d4599da2))
* a tapped lyrics line glides into place at once, and lines scrolled by hand keep their room ([d66f514](https://github.com/oneulddu/vitrine/commit/d66f514e943bc41923c5f828da6dcc8da2e61969))
* a wider chosen font no longer breaks words mid-line ([0a395e6](https://github.com/oneulddu/vitrine/commit/0a395e6276b60f7002add1ed7af3f9620b6ccbea)), closes [#14](https://github.com/oneulddu/vitrine/issues/14)
* Add to Liked Songs in the ⋯ menu shows a heart, not a white square ([74ca9ec](https://github.com/oneulddu/vitrine/commit/74ca9ec1bc7469cacb1995b888ac7c744bd9cda5))
* AirPods gestures stop listening on Cancel and hide Forget until learned ([083bbaa](https://github.com/oneulddu/vitrine/commit/083bbaa0b5f3c439bab2cd00ccbeef9c96e59e34))
* album cards and the playlist recommendations heading sit on the field ([6010e39](https://github.com/oneulddu/vitrine/commit/6010e3910c635524bcec8b09945bca9ef2b3c12b))
* album pages show the whole cover, not one cut at the sides ([64a0e00](https://github.com/oneulddu/vitrine/commit/64a0e0086da385f6a279ffda0d23913c9990e146))
* an album's animated cover starts at once on a second visit, even after a relaunch ([5b066fd](https://github.com/oneulddu/vitrine/commit/5b066fd614a616af67b58f26b5486a55d62eb584))
* an Apple Intelligence translation keeps its finished batches ([59fea3d](https://github.com/oneulddu/vitrine/commit/59fea3d1c504f38d16c154920846b08d822911f1))
* an artist logo fades across from its name ([f40c245](https://github.com/oneulddu/vitrine/commit/f40c24504d7f10a68756766a0054092d2db4a082))
* an artist page's pinned title bar shows the page's color, not a black band ([#28](https://github.com/oneulddu/vitrine/issues/28)) ([cc44038](https://github.com/oneulddu/vitrine/commit/cc440384feaa26d2cff98b1f06f9e237551fc32b))
* an artist's About photo shows whole, and the liked heart has no black disc ([f2f09f2](https://github.com/oneulddu/vitrine/commit/f2f09f2d00bc72d2fb6aabd96ce49b590a3bd2e2))
* an artist's meaning bubble stays on screen beside a second singer's line ([4123378](https://github.com/oneulddu/vitrine/commit/41233783d51f30275a94ccf156b10aadb0418798))
* an IPA build makes the flag table again when the Spotify version changes ([cdbbea9](https://github.com/oneulddu/vitrine/commit/cdbbea99748c43e55980b09d061ae1086dab853a))
* Animated artwork crosses over with the cover and holds Fluid still ([ba2c8b0](https://github.com/oneulddu/vitrine/commit/ba2c8b037af9842cf7191524d221a0b8d37c70fb))
* Apple Intelligence translates whole songs, each line in its place ([b66ce15](https://github.com/oneulddu/vitrine/commit/b66ce15f2be0b4c73c42441e863fb129237bb8af))
* Apple Intelligence translations finish, and Translate on iPhone tries twice ([2685a35](https://github.com/oneulddu/vitrine/commit/2685a35c062b3b4f686538da9130e9d0b02b4066))
* Apple Music lookups back off and match albums without edition suffixes ([6c9ac32](https://github.com/oneulddu/vitrine/commit/6c9ac32b13a0e9d67fc4981d62dc11c719ad5e81))
* Apple Music's tall animated covers fill the redesigned player ([#40](https://github.com/oneulddu/vitrine/issues/40)) ([b34944f](https://github.com/oneulddu/vitrine/commit/b34944fe33ef74e9b65f1b2b4f6e3daffef52c14))
* background Music Haptics finds songs outside the US catalog and cannot hang Spotify at launch ([f70d37e](https://github.com/oneulddu/vitrine/commit/f70d37ed864708f7c02e9a251b8f2caf4fe0bb2a))
* BiniLyrics lyrics keep Apple's translations and pronunciations ([408cbac](https://github.com/oneulddu/vitrine/commit/408cbac10b00e792e1719421606c61c09de6512d))
* changing the speed no longer makes the scrubber and lyrics jump ([2bcd974](https://github.com/oneulddu/vitrine/commit/2bcd974bd70281248acce886aed9c8fa13fc3c4d))
* deleting saved translations and Translate any song act at once ([a276e5d](https://github.com/oneulddu/vitrine/commit/a276e5d13b7b07c6fa813e0fe205d07dc6ba44be))
* each of Spotify's output units keeps its own mixer, clock and format ([8ce79fa](https://github.com/oneulddu/vitrine/commit/8ce79faa275db946861e9650e56d777ed39f3e50))
* flag overrides do less work on the main thread at launch ([eca0e47](https://github.com/oneulddu/vitrine/commit/eca0e476c7a3450f891d5862737ff86213b2faaa))
* Gemini fills partial translations and explains failures ([353785f](https://github.com/oneulddu/vitrine/commit/353785fbb52005a9fcdfae209ee1cd2848b1d7e9))
* Hide ads blocks the ad requests that Spotify's core sends ([34681b5](https://github.com/oneulddu/vitrine/commit/34681b548434cc312b4c1ac9b773ef38b277c69d))
* Hide ads drops the ad card under the native player ([036283a](https://github.com/oneulddu/vitrine/commit/036283a6f65078866c89454f3d65fd72ff84ece1)), closes [#10](https://github.com/oneulddu/vitrine/issues/10)
* Hide ads no longer blocks player routes whose names contain "ad" ([524d845](https://github.com/oneulddu/vitrine/commit/524d8454f0e6f70943716da6f1a50c1f496ad59f))
* Hide ads sets more of Spotify's ad flags ([85a24d0](https://github.com/oneulddu/vitrine/commit/85a24d0f9d1f86087a885cd2dc4b0dbde2e3ca5d))
* Home's large title scrolls away instead of covering the feed ([14861fd](https://github.com/oneulddu/vitrine/commit/14861fded58592d979bb72a5348a123cfb4dae48))
* Home's large top shelf no longer scrolls inside its own cell ([008e0ff](https://github.com/oneulddu/vitrine/commit/008e0ffd35f9cb5dc4ae2b78e56f606f202c90a6))
* immersive lyrics restore controls promptly and wait for slow sources ([e96b763](https://github.com/oneulddu/vitrine/commit/e96b76324923430fe22b90bc285b812cfa9a12ac))
* immersive lyrics wait for sheets and keep their clock and Karaoke mic ([eaa205f](https://github.com/oneulddu/vitrine/commit/eaa205f689f5ed25ef43e74337c542f9699c8d5d))
* Karaoke no longer bakes silence into the song when Spotify is slow to load it ([b151823](https://github.com/oneulddu/vitrine/commit/b1518231105f2cb0454091012fb8006ab2609bd4))
* Karaoke stays in step through seeks, crossfade, the end of the queue, calls and headphones ([9beeb05](https://github.com/oneulddu/vitrine/commit/9beeb054968bd1b71800eddd3554b36943d5a214))
* Live Activity buttons and AirPods route changes cannot hang Spotify at launch ([abe8256](https://github.com/oneulddu/vitrine/commit/abe82564591d9faf887b061ce1e745c95e01cf9d))
* lock screen Lyrics applies without a restart and keeps up with the lines ([ec75e5e](https://github.com/oneulddu/vitrine/commit/ec75e5e155480f2c3a0efac61835edcfc9a49987))
* lock screen lyrics keep moving while the screen is off ([2888e4e](https://github.com/oneulddu/vitrine/commit/2888e4e23a99584d0e3a590e72b7a8585e0bd1cf))
* long Thai lyrics lines wrap between their words ([2898c0f](https://github.com/oneulddu/vitrine/commit/2898c0f4a941189f6186f5ded34b6a2ee0cf4602))
* Lossless puts the streaming quality back only once Spotify has loaded its settings ([e4cc34b](https://github.com/oneulddu/vitrine/commit/e4cc34b6e284f6e464c9281b88e6606d03a29144))
* lyrics and the scrubber stay with the sound at other speeds ([1240ba1](https://github.com/oneulddu/vitrine/commit/1240ba1f5908e9afcdd3adb9c6833dadd758f5fc))
* lyrics fade out above the credit and the mic instead of running under them ([701b4a1](https://github.com/oneulddu/vitrine/commit/701b4a1049add726c7d03419801ab6622617ffb8))
* lyrics follow track changes while Spotify is in the background ([d859e5a](https://github.com/oneulddu/vitrine/commit/d859e5a2a3fba99d2825e44c38b41a21bbf9a804))
* Lyrics groups translation and line meanings apart from Display ([40e137a](https://github.com/oneulddu/vitrine/commit/40e137a0b9036aa12ad35180292060d8af29a363))
* lyrics opened again after a scroll show the line being sung ([72de07e](https://github.com/oneulddu/vitrine/commit/72de07ee76a0fe96a3802563be601127ab5df6eb))
* lyrics over moving artwork falls back to the right look ([1533974](https://github.com/oneulddu/vitrine/commit/15339746952406e10121b032f9c8d64bf80c3064))
* lyrics read as whole lines and their source stays legible ([da11176](https://github.com/oneulddu/vitrine/commit/da1117635490f12ec80217fc6f2cb32274e34186))
* Mix's transition cards stay under the lyrics, and the lyrics button wakes up on return ([3c9fe4e](https://github.com/oneulddu/vitrine/commit/3c9fe4ee89d04c6400f57ebc130d32f08f923b1e))
* Music Haptics plays again when iOS does not play the song in the background ([72b7f78](https://github.com/oneulddu/vitrine/commit/72b7f789e2da92fc7f81c7aa2456a9f5eef9ced9))
* Music Haptics says where it is paused ([3c62384](https://github.com/oneulddu/vitrine/commit/3c623848a5213045bff3da416d086f26d7bca9df))
* player artwork retries failed clips, respects motion settings and stays readable ([8694230](https://github.com/oneulddu/vitrine/commit/869423035933bc4625abf56aef212420c574b21b))
* Popular's last track fades out under See more and no longer shows through it ([5f0b03c](https://github.com/oneulddu/vitrine/commit/5f0b03c75a00d3b5006fff73104776f7f36c1607))
* releases no longer attach a .deb that misses the redesign's app changes ([effe661](https://github.com/oneulddu/vitrine/commit/effe661f4ff6e5e179d43e7ce992719f81945831))
* settings text grows with Dynamic Type and accent controls keep their contrast ([4ec81a0](https://github.com/oneulddu/vitrine/commit/4ec81a0069a8c23d38ea7a41fc373418c60fdd2d))
* settings use compact Spotify text with tiles and values only where needed ([76164b5](https://github.com/oneulddu/vitrine/commit/76164b570d4d4b8cadb62ca3b0e8ba5cf3141d7a))
* Show source says that Spicy Lyrics is always credited ([836a378](https://github.com/oneulddu/vitrine/commit/836a378b5f2afb51d245d041b8d0076d05116aca))
* shuffle and repeat work in radio and autoplay with Spoof Premium on ([49e4622](https://github.com/oneulddu/vitrine/commit/49e462268c755ef1f287fce73244241c6f02f4f7))
* speed and pitch does not pull Spotify's mixer twice after a failed render ([f0df3a8](https://github.com/oneulddu/vitrine/commit/f0df3a811f1d1f3f461665f1099cf65cdb488826))
* Speed and pitch makes its unit again when the output's format changes while it runs ([0d46ab7](https://github.com/oneulddu/vitrine/commit/0d46ab75ee8029bc834c41a8f76fe5af7bd5c8af))
* Speed and pitch stays out of the sleep timer and other sheets the player opens ([dde2ff5](https://github.com/oneulddu/vitrine/commit/dde2ff513544de81c3bc6530e53ca76e3dc87001))
* Speed, Pitch & Reverb opens sliders from the player's ⋯ again ([9ca0541](https://github.com/oneulddu/vitrine/commit/9ca0541e7252fd2470b2ed1b76070fa9b20d8207))
* Spoof Premium turns off the player core's ad-state fetching ([0603f40](https://github.com/oneulddu/vitrine/commit/0603f40c263b7a0704efe4e6425aaef64d480af6))
* Spotify 9.1.90's own glass tab bar stays off in both looks ([72b5acf](https://github.com/oneulddu/vitrine/commit/72b5acf3875c9bb1b1942d4550229879a65e4be8))
* Spotify no longer freezes after launch when EeveeSpotify is injected with its own lyrics on ([a07186b](https://github.com/oneulddu/vitrine/commit/a07186be91d23727caf8e310bd74542178f94838))
* Spotify no longer hangs at launch on a settings write ([8dbfb07](https://github.com/oneulddu/vitrine/commit/8dbfb07425cb9e2820924cde523b470e2f22a8e9))
* synced lyrics whose lines go back in time are read in time order ([ffd703e](https://github.com/oneulddu/vitrine/commit/ffd703ebc360bfb4b428b7d76cabcd7a1ffc4c97))
* tabs you add to the tab bar open their page again on Spotify 9.1.88 and later ([7421865](https://github.com/oneulddu/vitrine/commit/7421865deb7e507e59bd5648d5e4bc190d14ddc6))
* the album header no longer jumps when Play turns to Pause ([#25](https://github.com/oneulddu/vitrine/issues/25)) ([53e9922](https://github.com/oneulddu/vitrine/commit/53e9922ffccd218fea8e0540bfe1e27b7cf51088))
* the app changes warning names what the install lacks, and its settings say so too ([84ad4be](https://github.com/oneulddu/vitrine/commit/84ad4be502fc0f899b5cd61e4324025470118c51))
* the chosen font reaches all of Spotify's text, not just titles ([e9a9181](https://github.com/oneulddu/vitrine/commit/e9a918119463f058e62e6d23b0ee7a74a3ae8530)), closes [#14](https://github.com/oneulddu/vitrine/issues/14)
* the Connect relay asks the network a quarter as often and stops logging every answer ([6afe5ca](https://github.com/oneulddu/vitrine/commit/6afe5ca5c3b0bfbb830aefcb83d79acb3c82c004))
* the cover no longer covers the animated artwork after a relaunch ([52d602b](https://github.com/oneulddu/vitrine/commit/52d602b10a750b9172e53a9fdf0dc6d1580440dc)), closes [#19](https://github.com/oneulddu/vitrine/issues/19)
* the Gemini key prompt explains sharing and the meanings sheet uses glass ([aa056fd](https://github.com/oneulddu/vitrine/commit/aa056fdc1445f00c6e209c741640bf40b4127904))
* the large Home cards' covers reach the card's edges, square at the footer ([d74d05e](https://github.com/oneulddu/vitrine/commit/d74d05e49ed9a3cfb729698e22963aea9cf0bdb1))
* the light voice model loads with less free memory, and a model switch or removal leaves nothing behind ([a193d67](https://github.com/oneulddu/vitrine/commit/a193d6720f3ba9f310a1e9543b64248fdf58b140))
* the Live Activity asks ActivityKit only when it has something to send ([e79dd12](https://github.com/oneulddu/vitrine/commit/e79dd1249f1743969cea961a1d9af3a5dbfff249))
* the Live Activity ends when Spotify is swiped away, and a launch ends one left over ([8157d51](https://github.com/oneulddu/vitrine/commit/8157d51383fd0e56f0ce854b1b54f4b003953e78))
* the Live Activity follows a song that ends by itself while the iPhone is locked ([70780b2](https://github.com/oneulddu/vitrine/commit/70780b2636f1842bf440fd3090634810f0c0fe64))
* the Live Activity gets past refused updates and iOS's 8-hour limit ([7e7e4b8](https://github.com/oneulddu/vitrine/commit/7e7e4b8ed56617894481a0538507a33681d19687))
* the Live Activity names its controls for VoiceOver and gives the chips more room ([2299d9f](https://github.com/oneulddu/vitrine/commit/2299d9f8514a810e9a66074b800cab0e4272ddec))
* the Lock screen widget page keeps only the like and dislike buttons' flag ([90ce63c](https://github.com/oneulddu/vitrine/commit/90ce63cbac020f7bbfffaff2e62bc8c91e1dcdc2))
* the lock screen's lyrics go over the cover instead of the moving artwork while the iPhone is hot ([64e342b](https://github.com/oneulddu/vitrine/commit/64e342b4512b649c959a8c8bc7ecd4ade1997a78))
* the lock screen's progress bar no longer jumps back when lock screen lyrics let a line go ([57c099f](https://github.com/oneulddu/vitrine/commit/57c099feb443883302c342de572d4c4193dfeb4b))
* the lyrics and the scrubber start the next song when its audio does ([815ed20](https://github.com/oneulddu/vitrine/commit/815ed2005437b111bfbe5cac00ae7c51f68707c8))
* the minimized bar keeps tab names whole and restores both bars at a tap ([e6141da](https://github.com/oneulddu/vitrine/commit/e6141dad8c0be375644dc1a1cfbb0322d0963816))
* the Mod Settings row stays in the drawer and settings list ([396bf8f](https://github.com/oneulddu/vitrine/commit/396bf8fef20b90affa5c0063fcf9fe3a34cbb982))
* the native player's cover fills the room a hidden lyric preview left ([84af91e](https://github.com/oneulddu/vitrine/commit/84af91e99248c6d712312240740ee8aff5c5223b))
* the new Home look on large iPhones, its menu and test builds ([012679f](https://github.com/oneulddu/vitrine/commit/012679f144607622a93f9061a0c03f2ecdff970f))
* the now playing bar's glass stays on the track in a Jam, and the Jam strip gets its own pane ([33289e3](https://github.com/oneulddu/vitrine/commit/33289e326ae88ef55d5f2eebef56ce4c0326e83e))
* the pinned ⋯ moves with the page on a swipe back ([#35](https://github.com/oneulddu/vitrine/issues/35)) ([75b3e01](https://github.com/oneulddu/vitrine/commit/75b3e01af9833de5c297a85a503fdc8ca4e851fa))
* the player closes over one tab bar, and the card moves into the row faster ([d709508](https://github.com/oneulddu/vitrine/commit/d7095083ae5864c865d087a5b7bd02d821f1e0bf))
* the player opens and closes with its morph again on Spotify 9.1.88 and later ([5dfca94](https://github.com/oneulddu/vitrine/commit/5dfca94b1510a837f49809d24aa8ceee002172c2))
* the Player preview loads the playing track's clip when the player has none ([1bbbd66](https://github.com/oneulddu/vitrine/commit/1bbbd66115e24123fccc65c41101e45dd2fafd64))
* the player's device glyph stays centered and takes only its own touches ([c86b8cc](https://github.com/oneulddu/vitrine/commit/c86b8ccfe490491efad317120df868f2693443d6))
* the player's more menu opens on a finger's touch and runs each pick at once ([ef03e25](https://github.com/oneulddu/vitrine/commit/ef03e254777f1fdf9b02386d38c19e5964c64ba7))
* the playlist ⋯ sheet reads Mix off the curation row on screen ([7cafcb5](https://github.com/oneulddu/vitrine/commit/7cafcb5f48adf1488b0db4b42251996d06ad4a96))
* the profile avatar shows on the redesigned Home on Spotify 9.1.90 ([6ab5718](https://github.com/oneulddu/vitrine/commit/6ab5718e3eb78ebf63f75a791e9daca6bf79ac52))
* the profile avatar sits at the trailing edge of Library and Search on Spotify 9.1.90 ([e0a28fe](https://github.com/oneulddu/vitrine/commit/e0a28fee428bda50d5e14844ec862fcc3896b3e8))
* the redesign has no dark band at the bottom on Spotify 9.1.90 ([f37c4a6](https://github.com/oneulddu/vitrine/commit/f37c4a6cac13226e97be5307d19f78e10e35a8e6))
* the redesigned Home has no double gap where it drops a section ([c294690](https://github.com/oneulddu/vitrine/commit/c2946905ff14ff9f3de14d91d28af6bcd58e15c2))
* the redesigned Home keeps its colors while a Top picks cover loads again ([9eafa6b](https://github.com/oneulddu/vitrine/commit/9eafa6b6d95797632eea17376965d14606a28f77))
* the redesigned Home keeps Top picks through a filter change and uses fewer hooks ([3cbb09b](https://github.com/oneulddu/vitrine/commit/3cbb09b4285d0217e0998918dfc2c5d87d1caf6f))
* the redesigned Home's filter pill and avatar scroll away with the title ([9c8b1ad](https://github.com/oneulddu/vitrine/commit/9c8b1ad72c2adab3da98b6e10974b08009805d25))
* the redesigned Home's large shelf keeps its footer, and its hooks stay off other screens ([eb79dca](https://github.com/oneulddu/vitrine/commit/eb79dca3c3141a66e43f90f7eafd41a5e9c62d97))
* the redesigned Home's title fades even when a shelf is taller than the page ([bb87a61](https://github.com/oneulddu/vitrine/commit/bb87a61f4ca31ec6846969418d8b914b5be5d7ee))
* the redesigned pages' Play button is as wide as "Shuffle Play" ([3bb8cd5](https://github.com/oneulddu/vitrine/commit/3bb8cd5ac8ce152a7a700a54477a51ce47ddf223))
* the redesigned player shrinks into the now playing bar on close, not above it ([#27](https://github.com/oneulddu/vitrine/issues/27)) ([06aa1cf](https://github.com/oneulddu/vitrine/commit/06aa1cf08d6ad21b682645934c33b19747f4b11f))
* the redesigned player's cover fills the room the lyric preview left ([9b4d122](https://github.com/oneulddu/vitrine/commit/9b4d1225293eed539ff74195bb1ac81994a7cabe))
* the redesigned player's cover is full size and centered on a song with lyrics ([d188502](https://github.com/oneulddu/vitrine/commit/d18850278e47aa714ff4b39579d8f01378dcaf4f)), closes [#21](https://github.com/oneulddu/vitrine/issues/21)
* the redesigned player's footer hides the "From &lt;friend&gt;" chip ([24be95e](https://github.com/oneulddu/vitrine/commit/24be95ea9d42da80febf906500964300452cf0c5))
* the redesigned player's header is no longer blurred ([4184748](https://github.com/oneulddu/vitrine/commit/4184748928d2e000d027922d193f9afa3e5d4753))
* the redesigned player's volume row never covers the controls ([#32](https://github.com/oneulddu/vitrine/issues/32)) ([9b614c1](https://github.com/oneulddu/vitrine/commit/9b614c1d7ae4b78582acfd9683d84f1ff89a583a))
* the translate menu is offered only for songs in another language ([e276aa2](https://github.com/oneulddu/vitrine/commit/e276aa2c10a4f085e4d3fcb95f61b600585c45cc))
* the translate menu shows for K-pop with little or romanized Korean ([f16f182](https://github.com/oneulddu/vitrine/commit/f16f1827550202a0470325db01562f3963c9a5f2))
* the translate menu tells songs in another language by their lines ([46cf87e](https://github.com/oneulddu/vitrine/commit/46cf87ea83cdd960fe59ff28855ae5978242dee2))
* the Translation language choice Any says it means the iPhone's language ([500e023](https://github.com/oneulddu/vitrine/commit/500e023a61439ea2adbea5c6dfb737a9a944edde))
* the tweak compiles with Xcode 26 again ([cd8b70f](https://github.com/oneulddu/vitrine/commit/cd8b70fab5220379c3a882b4340d46fe984be7b3))
* the welcome tour and the mod's sheets stay dark in light mode ([d58cca4](https://github.com/oneulddu/vitrine/commit/d58cca4658fcadfdaaa4ceeb9a4eb1afe5244c24))
* Top picks cards have no empty band under their text ([22bcc7f](https://github.com/oneulddu/vitrine/commit/22bcc7ff9852de72aaac521beea132ec90ae837f))
* Top picks finds the Cards from shelf before it is on screen ([#42](https://github.com/oneulddu/vitrine/issues/42)) ([7c53f20](https://github.com/oneulddu/vitrine/commit/7c53f20402b1a2785e93668cba821516657b47cc))
* Top picks stays through a pull to refresh and a scroll back up ([#42](https://github.com/oneulddu/vitrine/issues/42)) ([836f9a5](https://github.com/oneulddu/vitrine/commit/836f9a523171e683a8f2b3bed20e4574a28e0a5e))
* Translate with Gemini gets through when Gemini is busy ([48b03e5](https://github.com/oneulddu/vitrine/commit/48b03e57645724decd28d970766260927b1e2b63))
* with Karaoke on, lyrics stay with the sound at other speeds ([19a418c](https://github.com/oneulddu/vitrine/commit/19a418cf29ee07046da1561f567a27d73ba5e63a))
* with Reduce Motion on, layout changes crossfade and a paused cover dims ([e7a2482](https://github.com/oneulddu/vitrine/commit/e7a24827b2f471ca336d63e3e6017fd63d7be8b3))

## [1.0.0-beta.13](https://github.com/My-Name-Is-Jeff/vitrine/compare/v1.0.0-beta.12...v1.0.0-beta.13) (2026-10-12)


### Features

* Karaoke can use a light voice model for older iPhones ([a663fcf](https://github.com/My-Name-Is-Jeff/vitrine/commit/a663fcf8389677abc4e4a5c32361f498ed2071f8))
* Mod Settings' main page has new groups and icons ([31db7ae](https://github.com/My-Name-Is-Jeff/vitrine/commit/31db7aedc342899697ae8946d5ce5550831aaf9c))
* the links in a Genius line meaning can be tapped ([#31](https://github.com/My-Name-Is-Jeff/vitrine/issues/31)) ([39704a2](https://github.com/My-Name-Is-Jeff/vitrine/commit/39704a20228752b6583e66552f3c68b659b7d196))
* the lock screen can show the lyrics over the moving artwork ([1aef54b](https://github.com/My-Name-Is-Jeff/vitrine/commit/1aef54bf72e9c11aef477365bb780bbbd840a63d))
* the lock screen's star switches between moving artwork and lyrics ([720017e](https://github.com/My-Name-Is-Jeff/vitrine/commit/720017e5439e97898086945b2244e26f7e042dc6)), closes [#33](https://github.com/My-Name-Is-Jeff/vitrine/issues/33)
* the redesign's mini player can hide its like button ([0c472c4](https://github.com/My-Name-Is-Jeff/vitrine/commit/0c472c4558e72cdaa44f2d0b3b2b9b9ab079ef36))
* the redesigned Home gets large cards, tinted shortcuts and its own settings page ([f9f672a](https://github.com/My-Name-Is-Jeff/vitrine/commit/f9f672a08729921cdb8948bf2258663c5e3ffb5e))
* the Visualizer glows in the cover's colors with the kick at its centre ([4c28e09](https://github.com/My-Name-Is-Jeff/vitrine/commit/4c28e0978ec94dff97ef1ce87e72e6bbdb1e3fc1))


### Fixes

* lyrics over moving artwork falls back to the right look ([1533974](https://github.com/My-Name-Is-Jeff/vitrine/commit/15339746952406e10121b032f9c8d64bf80c3064))
* the large Home cards' covers reach the card's edges, square at the footer ([d74d05e](https://github.com/My-Name-Is-Jeff/vitrine/commit/d74d05e49ed9a3cfb729698e22963aea9cf0bdb1))
* the light voice model loads with less free memory, and a model switch or removal leaves nothing behind ([a193d67](https://github.com/My-Name-Is-Jeff/vitrine/commit/a193d6720f3ba9f310a1e9543b64248fdf58b140))
* the new Home look on large iPhones, its menu and test builds ([012679f](https://github.com/My-Name-Is-Jeff/vitrine/commit/012679f144607622a93f9061a0c03f2ecdff970f))
* the redesigned Home keeps Top picks through a filter change and uses fewer hooks ([3cbb09b](https://github.com/My-Name-Is-Jeff/vitrine/commit/3cbb09b4285d0217e0998918dfc2c5d87d1caf6f))
* the redesigned Home's large shelf keeps its footer, and its hooks stay off other screens ([eb79dca](https://github.com/My-Name-Is-Jeff/vitrine/commit/eb79dca3c3141a66e43f90f7eafd41a5e9c62d97))
* the redesigned Home's title fades even when a shelf is taller than the page ([bb87a61](https://github.com/My-Name-Is-Jeff/vitrine/commit/bb87a61f4ca31ec6846969418d8b914b5be5d7ee))
* the redesigned player's volume row never covers the controls ([#32](https://github.com/My-Name-Is-Jeff/vitrine/issues/32)) ([9b614c1](https://github.com/My-Name-Is-Jeff/vitrine/commit/9b614c1d7ae4b78582acfd9683d84f1ff89a583a))

## [1.0.0-beta.12](https://github.com/My-Name-Is-Jeff/vitrine/compare/v1.0.0-beta.11...v1.0.0-beta.12) (2026-10-11)


### Features

* a swiped close of the redesigned player also finishes faster ([210dc7e](https://github.com/My-Name-Is-Jeff/vitrine/commit/210dc7e7e6faf42ec2701a4dab7067e7453476d4))
* AirPods gestures get a Chime on activation switch and Apple's names ([3f9d5b5](https://github.com/My-Name-Is-Jeff/vitrine/commit/3f9d5b55840ae2d64c83903ed5f97e22cca30a62))
* Hide controls automatically leaves only the lyrics ([e145ea5](https://github.com/My-Name-Is-Jeff/vitrine/commit/e145ea5e8ba12aea2f8186d262b962c185dfa5b7))
* Lossless files plays your own FLACs in place of Spotify's stream ([6db05b2](https://github.com/My-Name-Is-Jeff/vitrine/commit/6db05b212213137344f88f4ea5dc243fd941d73d))
* Lyrics for every track is on by default ([f4fe287](https://github.com/My-Name-Is-Jeff/vitrine/commit/f4fe287559a868b4d004eb5042e2054a57a1b4dd))
* the redesign's Albums & artists page splits into Albums and Artists ([b46ac4c](https://github.com/My-Name-Is-Jeff/vitrine/commit/b46ac4c4a113829b6c32ba92f6b3e1201777ce2c))
* the redesign's Artists page hides Artist pick, Release countdown and About ([0a5e765](https://github.com/My-Name-Is-Jeff/vitrine/commit/0a5e765e7fcf884654bc48cfa713ab1ec30f2edc))
* the redesigned player collapses into the now playing bar faster ([7a51053](https://github.com/My-Name-Is-Jeff/vitrine/commit/7a51053c3edb888cde26fa495edc127ff480b547))
* the tour ends with an Easy to miss card ([739d14f](https://github.com/My-Name-Is-Jeff/vitrine/commit/739d14f21e0945dbac5fd8f10f2d083c524183cb))
* the tour offers one No ads switch ([02aaada](https://github.com/My-Name-Is-Jeff/vitrine/commit/02aaadab9a804c007219baa2a8c88ddc79fbb56a))


### Fixes

* Add to Liked Songs in the ⋯ menu shows a heart, not a white square ([74ca9ec](https://github.com/My-Name-Is-Jeff/vitrine/commit/74ca9ec1bc7469cacb1995b888ac7c744bd9cda5))
* album pages show the whole cover, not one cut at the sides ([64a0e00](https://github.com/My-Name-Is-Jeff/vitrine/commit/64a0e0086da385f6a279ffda0d23913c9990e146))
* an artist page's pinned title bar shows the page's color, not a black band ([#28](https://github.com/My-Name-Is-Jeff/vitrine/issues/28)) ([cc44038](https://github.com/My-Name-Is-Jeff/vitrine/commit/cc440384feaa26d2cff98b1f06f9e237551fc32b))
* Home's large top shelf no longer scrolls inside its own cell ([008e0ff](https://github.com/My-Name-Is-Jeff/vitrine/commit/008e0ffd35f9cb5dc4ae2b78e56f606f202c90a6))
* Live Activity buttons and AirPods route changes cannot hang Spotify at launch ([abe8256](https://github.com/My-Name-Is-Jeff/vitrine/commit/abe82564591d9faf887b061ce1e745c95e01cf9d))
* lock screen lyrics keep moving while the screen is off ([2888e4e](https://github.com/My-Name-Is-Jeff/vitrine/commit/2888e4e23a99584d0e3a590e72b7a8585e0bd1cf))
* Music Haptics plays again when iOS does not play the song in the background ([72b7f78](https://github.com/My-Name-Is-Jeff/vitrine/commit/72b7f789e2da92fc7f81c7aa2456a9f5eef9ced9))
* the album header no longer jumps when Play turns to Pause ([#25](https://github.com/My-Name-Is-Jeff/vitrine/issues/25)) ([53e9922](https://github.com/My-Name-Is-Jeff/vitrine/commit/53e9922ffccd218fea8e0540bfe1e27b7cf51088))
* the redesigned player shrinks into the now playing bar on close, not above it ([#27](https://github.com/My-Name-Is-Jeff/vitrine/issues/27)) ([06aa1cf](https://github.com/My-Name-Is-Jeff/vitrine/commit/06aa1cf08d6ad21b682645934c33b19747f4b11f))

## [1.0.0-beta.11](https://github.com/My-Name-Is-Jeff/vitrine/compare/v1.0.0-beta.10...v1.0.0-beta.11) (2026-10-10)


### Features

* Follow the cover paints the player's lit controls in the cover's color ([345b6ae](https://github.com/My-Name-Is-Jeff/vitrine/commit/345b6aec078c5c7d7d020f15f0b38a3d109712c6))
* Karaoke can ignore memory warnings ([e471bac](https://github.com/My-Name-Is-Jeff/vitrine/commit/e471bac2ac6ab41ec44125eefda0d50599daf196))
* Plain checkmark shows a saved song's tick without its circle ([873a4e4](https://github.com/My-Name-Is-Jeff/vitrine/commit/873a4e4fdbb883a7cd9a784cb5c42025ec8c5b8b))
* the redesigned player has a volume slider under its controls ([16bb8aa](https://github.com/My-Name-Is-Jeff/vitrine/commit/16bb8aac682d8bed8b8c980c3ce5bbe37bcf2b51))
* the redesigned player shows the lyrics preview as Spotify's lyrics setting has it ([40c9146](https://github.com/My-Name-Is-Jeff/vitrine/commit/40c914663fe32260e386ee335502815bec053e3c))
* Top picks draws Home's first shelf large ([f5ddc29](https://github.com/My-Name-Is-Jeff/vitrine/commit/f5ddc29d042c5dda865a4cd84fb037adf814a0a4))


### Fixes

* Hide ads drops the ad card under the native player ([036283a](https://github.com/My-Name-Is-Jeff/vitrine/commit/036283a6f65078866c89454f3d65fd72ff84ece1)), closes [#10](https://github.com/My-Name-Is-Jeff/vitrine/issues/10)
* tabs you add to the tab bar open their page again on Spotify 9.1.88 and later ([7421865](https://github.com/My-Name-Is-Jeff/vitrine/commit/7421865deb7e507e59bd5648d5e4bc190d14ddc6))
* the player opens and closes with its morph again on Spotify 9.1.88 and later ([5dfca94](https://github.com/My-Name-Is-Jeff/vitrine/commit/5dfca94b1510a837f49809d24aa8ceee002172c2))
* the redesigned Home has no double gap where it drops a section ([c294690](https://github.com/My-Name-Is-Jeff/vitrine/commit/c2946905ff14ff9f3de14d91d28af6bcd58e15c2))
* the redesigned pages' Play button is as wide as "Shuffle Play" ([3bb8cd5](https://github.com/My-Name-Is-Jeff/vitrine/commit/3bb8cd5ac8ce152a7a700a54477a51ce47ddf223))
* the redesigned player's cover is full size and centered on a song with lyrics ([d188502](https://github.com/My-Name-Is-Jeff/vitrine/commit/d18850278e47aa714ff4b39579d8f01378dcaf4f)), closes [#21](https://github.com/My-Name-Is-Jeff/vitrine/issues/21)
* the redesigned player's header is no longer blurred ([4184748](https://github.com/My-Name-Is-Jeff/vitrine/commit/4184748928d2e000d027922d193f9afa3e5d4753))
* Top picks cards have no empty band under their text ([22bcc7f](https://github.com/My-Name-Is-Jeff/vitrine/commit/22bcc7ff9852de72aaac521beea132ec90ae837f))

## [1.0.0-beta.10](https://github.com/My-Name-Is-Jeff/vitrine/compare/v1.0.0-beta.9...v1.0.0-beta.10) (2026-10-10)


### Features

* Spatial voice has Distance, Room, Back in front and Instruments width ([f2330a0](https://github.com/My-Name-Is-Jeff/vitrine/commit/f2330a0a2d2b549e104c1c0444f89881ffec6cdd))
* the lyrics credit comes after the last line ([f4e0a1c](https://github.com/My-Name-Is-Jeff/vitrine/commit/f4e0a1c9bcc9cf45fa4ea6c827c9b443adc1ec71))


### Fixes

* a wider chosen font no longer breaks words mid-line ([0a395e6](https://github.com/My-Name-Is-Jeff/vitrine/commit/0a395e6276b60f7002add1ed7af3f9620b6ccbea)), closes [#14](https://github.com/My-Name-Is-Jeff/vitrine/issues/14)
* Hide ads blocks the ad requests that Spotify's core sends ([34681b5](https://github.com/My-Name-Is-Jeff/vitrine/commit/34681b548434cc312b4c1ac9b773ef38b277c69d))
* lyrics and the scrubber stay with the sound at other speeds ([1240ba1](https://github.com/My-Name-Is-Jeff/vitrine/commit/1240ba1f5908e9afcdd3adb9c6833dadd758f5fc))
* lyrics opened again after a scroll show the line being sung ([72de07e](https://github.com/My-Name-Is-Jeff/vitrine/commit/72de07ee76a0fe96a3802563be601127ab5df6eb))
* Music Haptics says where it is paused ([3c62384](https://github.com/My-Name-Is-Jeff/vitrine/commit/3c623848a5213045bff3da416d086f26d7bca9df))
* Show source says that Spicy Lyrics is always credited ([836a378](https://github.com/My-Name-Is-Jeff/vitrine/commit/836a378b5f2afb51d245d041b8d0076d05116aca))
* the chosen font reaches all of Spotify's text, not just titles ([e9a9181](https://github.com/My-Name-Is-Jeff/vitrine/commit/e9a918119463f058e62e6d23b0ee7a74a3ae8530)), closes [#14](https://github.com/My-Name-Is-Jeff/vitrine/issues/14)
* the cover no longer covers the animated artwork after a relaunch ([52d602b](https://github.com/My-Name-Is-Jeff/vitrine/commit/52d602b10a750b9172e53a9fdf0dc6d1580440dc)), closes [#19](https://github.com/My-Name-Is-Jeff/vitrine/issues/19)
* the redesign has no dark band at the bottom on Spotify 9.1.90 ([f37c4a6](https://github.com/My-Name-Is-Jeff/vitrine/commit/f37c4a6cac13226e97be5307d19f78e10e35a8e6))
* with Karaoke on, lyrics stay with the sound at other speeds ([19a418c](https://github.com/My-Name-Is-Jeff/vitrine/commit/19a418cf29ee07046da1561f567a27d73ba5e63a))

## [1.0.0-beta.9](https://github.com/My-Name-Is-Jeff/vitrine/compare/v1.0.0-beta.8...v1.0.0-beta.9) (2026-10-10)


### Features

* Share diagnostics, and the ad counts say what each hook checked ([bad3c46](https://github.com/My-Name-Is-Jeff/vitrine/commit/bad3c4610a37145b32a37c8e4774e93c4b2261b5))


### Fixes

* Hide ads no longer blocks player routes whose names contain "ad" ([524d845](https://github.com/My-Name-Is-Jeff/vitrine/commit/524d8454f0e6f70943716da6f1a50c1f496ad59f))
* Spoof Premium turns off the player core's ad-state fetching ([0603f40](https://github.com/My-Name-Is-Jeff/vitrine/commit/0603f40c263b7a0704efe4e6425aaef64d480af6))
* the profile avatar sits at the trailing edge of Library and Search on Spotify 9.1.90 ([e0a28fe](https://github.com/My-Name-Is-Jeff/vitrine/commit/e0a28fee428bda50d5e14844ec862fcc3896b3e8))

## [1.0.0-beta.8](https://github.com/My-Name-Is-Jeff/vitrine/compare/v1.0.0-beta.7...v1.0.0-beta.8) (2026-10-09)


### Features

* K-pop with a verse in Korean gets the translate menu, and any song can ([a74efe4](https://github.com/My-Name-Is-Jeff/vitrine/commit/a74efe48e2d09094ccd5b4d85b361da2203fcedb))
* Karaoke's settings can hide the mic on the lyrics ([b424aa6](https://github.com/My-Name-Is-Jeff/vitrine/commit/b424aa642de5470da030638358fa4929ce953f5c))
* Spotify 9.1.88 is supported, and 9.1.90 likely works ([f1fb6f7](https://github.com/My-Name-Is-Jeff/vitrine/commit/f1fb6f7798d920135f4a5456cd1e2e023c6fb7c0))


### Fixes

* Apple Intelligence translates whole songs, each line in its place ([b66ce15](https://github.com/My-Name-Is-Jeff/vitrine/commit/b66ce15f2be0b4c73c42441e863fb129237bb8af))
* changing the speed no longer makes the scrubber and lyrics jump ([2bcd974](https://github.com/My-Name-Is-Jeff/vitrine/commit/2bcd974bd70281248acce886aed9c8fa13fc3c4d))
* deleting saved translations and Translate any song act at once ([a276e5d](https://github.com/My-Name-Is-Jeff/vitrine/commit/a276e5d13b7b07c6fa813e0fe205d07dc6ba44be))
* Hide ads sets more of Spotify's ad flags ([85a24d0](https://github.com/My-Name-Is-Jeff/vitrine/commit/85a24d0f9d1f86087a885cd2dc4b0dbde2e3ca5d))
* shuffle and repeat work in radio and autoplay with Spoof Premium on ([49e4622](https://github.com/My-Name-Is-Jeff/vitrine/commit/49e462268c755ef1f287fce73244241c6f02f4f7))
* Speed, Pitch & Reverb opens sliders from the player's ⋯ again ([9ca0541](https://github.com/My-Name-Is-Jeff/vitrine/commit/9ca0541e7252fd2470b2ed1b76070fa9b20d8207))
* Spotify 9.1.90's own glass tab bar stays off in both looks ([72b5acf](https://github.com/My-Name-Is-Jeff/vitrine/commit/72b5acf3875c9bb1b1942d4550229879a65e4be8))
* the app changes warning names what the install lacks, and its settings say so too ([84ad4be](https://github.com/My-Name-Is-Jeff/vitrine/commit/84ad4be502fc0f899b5cd61e4324025470118c51))
* the profile avatar shows on the redesigned Home on Spotify 9.1.90 ([6ab5718](https://github.com/My-Name-Is-Jeff/vitrine/commit/6ab5718e3eb78ebf63f75a791e9daca6bf79ac52))
* the translate menu shows for K-pop with little or romanized Korean ([f16f182](https://github.com/My-Name-Is-Jeff/vitrine/commit/f16f1827550202a0470325db01562f3963c9a5f2))
* the translate menu tells songs in another language by their lines ([46cf87e](https://github.com/My-Name-Is-Jeff/vitrine/commit/46cf87ea83cdd960fe59ff28855ae5978242dee2))
* Translate with Gemini gets through when Gemini is busy ([48b03e5](https://github.com/My-Name-Is-Jeff/vitrine/commit/48b03e57645724decd28d970766260927b1e2b63))

## [1.0.0-beta.7](https://github.com/My-Name-Is-Jeff/vitrine/compare/v1.0.0-beta.6...v1.0.0-beta.7) (2026-10-08)


### Fixes

* the tweak compiles with Xcode 26 again ([cd8b70f](https://github.com/My-Name-Is-Jeff/vitrine/commit/cd8b70fab5220379c3a882b4340d46fe984be7b3))

## [1.0.0-beta.6](https://github.com/My-Name-Is-Jeff/vitrine/compare/v1.0.0-beta.5...v1.0.0-beta.6) (2026-10-08)


### Features

* Apple Intelligence translates each batch knowing the lines before it ([eef2591](https://github.com/My-Name-Is-Jeff/vitrine/commit/eef25912738fe2f47f1589686701816a5cc8f06c))
* BiniLyrics finds the exact recording by its ISRC ([15a36f8](https://github.com/My-Name-Is-Jeff/vitrine/commit/15a36f8ee1712fd253cde7a117af5bf891a958b9))
* Karaoke runs on any iPhone with iOS 18 that has enough free memory when the model loads ([37abd95](https://github.com/My-Name-Is-Jeff/vitrine/commit/37abd95adfff6c720a1c3fab7ffc5313565abf05))
* lyrics translate on the iPhone, with Apple's Translate or Apple Intelligence ([86065ee](https://github.com/My-Name-Is-Jeff/vitrine/commit/86065ee4c13981178f67149c6c5a8ce598057c1f))
* translations are saved, and Apple Intelligence shows each batch as it comes ([d59b64e](https://github.com/My-Name-Is-Jeff/vitrine/commit/d59b64edd0b84a35dafe539472a8c31c899ff300))


### Fixes

* an Apple Intelligence translation keeps its finished batches ([59fea3d](https://github.com/My-Name-Is-Jeff/vitrine/commit/59fea3d1c504f38d16c154920846b08d822911f1))
* an artist's meaning bubble stays on screen beside a second singer's line ([4123378](https://github.com/My-Name-Is-Jeff/vitrine/commit/41233783d51f30275a94ccf156b10aadb0418798))
* Apple Intelligence translations finish, and Translate on iPhone tries twice ([2685a35](https://github.com/My-Name-Is-Jeff/vitrine/commit/2685a35c062b3b4f686538da9130e9d0b02b4066))
* BiniLyrics lyrics keep Apple's translations and pronunciations ([408cbac](https://github.com/My-Name-Is-Jeff/vitrine/commit/408cbac10b00e792e1719421606c61c09de6512d))
* the translate menu is offered only for songs in another language ([e276aa2](https://github.com/My-Name-Is-Jeff/vitrine/commit/e276aa2c10a4f085e4d3fcb95f61b600585c45cc))
* the Translation language choice Any says it means the iPhone's language ([500e023](https://github.com/My-Name-Is-Jeff/vitrine/commit/500e023a61439ea2adbea5c6dfb737a9a944edde))

## [1.0.0-beta.5](https://github.com/My-Name-Is-Jeff/vitrine/compare/v1.0.0-beta.4...v1.0.0-beta.5) (2026-10-08)


### Features

* Spotify 9.1.88 likely works, and its glass switch is pinned to the default ([f2fb18c](https://github.com/My-Name-Is-Jeff/vitrine/commit/f2fb18ccf21d22b51e3cb042a4d31d6bc8e066c1))


### Fixes

* an IPA build makes the flag table again when the Spotify version changes ([cdbbea9](https://github.com/My-Name-Is-Jeff/vitrine/commit/cdbbea99748c43e55980b09d061ae1086dab853a))

## [1.0.0-beta.4](https://github.com/My-Name-Is-Jeff/vitrine/compare/v1.0.0-beta.3...v1.0.0-beta.4) (2026-10-08)


### Fixes

* an artist's About photo shows whole, and the liked heart has no black disc ([f2f09f2](https://github.com/My-Name-Is-Jeff/vitrine/commit/f2f09f2d00bc72d2fb6aabd96ce49b590a3bd2e2))

## [1.0.0-beta.3](https://github.com/My-Name-Is-Jeff/vitrine/compare/v1.0.0-beta.2...v1.0.0-beta.3) (2026-10-08)


### Features

* an untested option keeps Spotify's Apple Watch app in the build ([9becfa3](https://github.com/My-Name-Is-Jeff/vitrine/commit/9becfa31f43dbaf1b14f6701a8ed7d7b11cf862a))
* Fluid artwork gets Speed, Warp, Blur, Saturation and Brightness sliders ([4e00fd0](https://github.com/My-Name-Is-Jeff/vitrine/commit/4e00fd025a5f4c4be889d5eb4ac7f9d253ca6eb3))
* Karaoke prepares the Neural Engine in the background after an update ([e6d9dc4](https://github.com/My-Name-Is-Jeff/vitrine/commit/e6d9dc410aa0c8b7e69ede09ef03e4bc9bf427a8))
* Karaoke's status says if it runs on the Neural Engine or the CPU ([c265e82](https://github.com/My-Name-Is-Jeff/vitrine/commit/c265e82d25e82eff801faf60d3699f5c2dc29d05))
* the lock screen lyrics switch is on the Lock screen page too ([7f4a8cf](https://github.com/My-Name-Is-Jeff/vitrine/commit/7f4a8cf089c653450b1a711282415f3ee350bc39))
* the mini player shows the title over the artists, as the Music app does ([1457e19](https://github.com/My-Name-Is-Jeff/vitrine/commit/1457e19a6250fbf05f3b8a936a0c72be107b0413))
* Vitrine says when the redesign runs without the IPA's app changes ([bbb9931](https://github.com/My-Name-Is-Jeff/vitrine/commit/bbb9931b0d75f4613ec561594d45ae7b7727dd19))


### Fixes

* an album's animated cover starts at once on a second visit, even after a relaunch ([5b066fd](https://github.com/My-Name-Is-Jeff/vitrine/commit/5b066fd614a616af67b58f26b5486a55d62eb584))
* background Music Haptics finds songs outside the US catalog and cannot hang Spotify at launch ([f70d37e](https://github.com/My-Name-Is-Jeff/vitrine/commit/f70d37ed864708f7c02e9a251b8f2caf4fe0bb2a))
* Home's large title scrolls away instead of covering the feed ([14861fd](https://github.com/My-Name-Is-Jeff/vitrine/commit/14861fded58592d979bb72a5348a123cfb4dae48))
* Karaoke no longer bakes silence into the song when Spotify is slow to load it ([b151823](https://github.com/My-Name-Is-Jeff/vitrine/commit/b1518231105f2cb0454091012fb8006ab2609bd4))
* Karaoke stays in step through seeks, crossfade, the end of the queue, calls and headphones ([9beeb05](https://github.com/My-Name-Is-Jeff/vitrine/commit/9beeb054968bd1b71800eddd3554b36943d5a214))
* lock screen Lyrics applies without a restart and keeps up with the lines ([ec75e5e](https://github.com/My-Name-Is-Jeff/vitrine/commit/ec75e5e155480f2c3a0efac61835edcfc9a49987))
* Mix's transition cards stay under the lyrics, and the lyrics button wakes up on return ([3c9fe4e](https://github.com/My-Name-Is-Jeff/vitrine/commit/3c9fe4ee89d04c6400f57ebc130d32f08f923b1e))
* Popular's last track fades out under See more and no longer shows through it ([5f0b03c](https://github.com/My-Name-Is-Jeff/vitrine/commit/5f0b03c75a00d3b5006fff73104776f7f36c1607))
* releases no longer attach a .deb that misses the redesign's app changes ([effe661](https://github.com/My-Name-Is-Jeff/vitrine/commit/effe661f4ff6e5e179d43e7ce992719f81945831))
* the Connect relay asks the network a quarter as often and stops logging every answer ([6afe5ca](https://github.com/My-Name-Is-Jeff/vitrine/commit/6afe5ca5c3b0bfbb830aefcb83d79acb3c82c004))
* the Live Activity asks ActivityKit only when it has something to send ([e79dd12](https://github.com/My-Name-Is-Jeff/vitrine/commit/e79dd1249f1743969cea961a1d9af3a5dbfff249))
* the lyrics and the scrubber start the next song when its audio does ([815ed20](https://github.com/My-Name-Is-Jeff/vitrine/commit/815ed2005437b111bfbe5cac00ae7c51f68707c8))
* with Reduce Motion on, layout changes crossfade and a paused cover dims ([e7a2482](https://github.com/My-Name-Is-Jeff/vitrine/commit/e7a24827b2f471ca336d63e3e6017fd63d7be8b3))

## [1.0.0-beta.2](https://github.com/My-Name-Is-Jeff/vitrine/compare/v1.0.0-beta.1...v1.0.0-beta.2) (2026-10-07)


### Features

* Vitrine offers to delete what the earlier tweak left in Spotify's storage ([c9e0d21](https://github.com/My-Name-Is-Jeff/vitrine/commit/c9e0d2113d0f3d880f7b21ec667d3b3fc5bf2bc3))


### Fixes

* the player closes over one tab bar, and the card moves into the row faster ([d709508](https://github.com/My-Name-Is-Jeff/vitrine/commit/d7095083ae5864c865d087a5b7bd02d821f1e0bf))
* the welcome tour and the mod's sheets stay dark in light mode ([d58cca4](https://github.com/My-Name-Is-Jeff/vitrine/commit/d58cca4658fcadfdaaa4ceeb9a4eb1afe5244c24))

## [1.0.0-beta.1](https://github.com/My-Name-Is-Jeff/vitrine/compare/v0.21.1...v1.0.0-beta.1) (2026-10-07)


### Features

* a headphone correction can follow its output ([9ca3200](https://github.com/My-Name-Is-Jeff/vitrine/commit/9ca3200e55f4062d21251a36b8f02a44460e78cd))
* a held word's letters rise in a wave in the redesign's lyrics ([5294cb4](https://github.com/My-Name-Is-Jeff/vitrine/commit/5294cb414f7d0ba71f6441d9bded79839eb27b53))
* a Reverb slider joins speed and pitch in the player's ⋯ menu ([5816a93](https://github.com/My-Name-Is-Jeff/vitrine/commit/5816a9323acbb98beef72965c676d14bf7d4f1b1))
* a setting that waits on a switch stays grayed out under it, and a tap on it nudges the switch ([145f6fd](https://github.com/My-Name-Is-Jeff/vitrine/commit/145f6fd3d6343e78fe5051d204d1a000c904b177))
* a tab you added lights up on the glass bar while its page is up, and a second tap goes back to it ([f9bf609](https://github.com/My-Name-Is-Jeff/vitrine/commit/f9bf6098ca5688576cd10b992a22eb33448fd2ef))
* a tap around the redesigned player's progress bar seeks the way a drag does ([43182d6](https://github.com/My-Name-Is-Jeff/vitrine/commit/43182d620f7b02a9f6c4538c6ac01b7ad4a487c0))
* a Visualizer background draws the song as calm hills behind the player ([0c08884](https://github.com/My-Name-Is-Jeff/vitrine/commit/0c08884f98220eda6140ed8ba63194f28450092a))
* a What's new sheet on the first launch after an update, and again from the Mod page ([c21cbcc](https://github.com/My-Name-Is-Jeff/vitrine/commit/c21cbcc6dd0cecfda462f7dad3c1590537fbde5e))
* Accent color offers a preset menu and a saved custom color ([d36d7c6](https://github.com/My-Name-Is-Jeff/vitrine/commit/d36d7c63e37d74e25627129e26cc6858b71fbb97))
* Accent color offers Apple Music red under either look ([ab7796c](https://github.com/My-Name-Is-Jeff/vitrine/commit/ab7796c7756f092276af20ec9d0dea1f53be4cb3))
* Add a tab opens a sheet with a name, link and icon picker ([8c8a08e](https://github.com/My-Name-Is-Jeff/vitrine/commit/8c8a08e245f8ed6ac4baac3668f14416a04d5144))
* AirPods gestures learn your nod and shake to like or skip ([00f37f5](https://github.com/My-Name-Is-Jeff/vitrine/commit/00f37f5c3c64424c4fd6db93f3c6fbd68505a8ef))
* AirPods gestures teach each selected action with a live head preview ([2158656](https://github.com/My-Name-Is-Jeff/vitrine/commit/21586567e05fda99d2c169810c7552ac0737155b))
* Albums & artists has a switch for each section the redesign hides on album and artist pages ([1919208](https://github.com/My-Name-Is-Jeff/vitrine/commit/191920801da080e606e9ed05617bd6642d817d50))
* Albums & artists offers cover, logo and download options ([5e3151b](https://github.com/My-Name-Is-Jeff/vitrine/commit/5e3151bb9723c325842120a5b7c2b4d789373cf2))
* an album's track rows drop the artist line that repeats the album's ([7f6ed3d](https://github.com/My-Name-Is-Jeff/vitrine/commit/7f6ed3de7ce20bd67221439f0c097e36e4e2492c))
* Animated artwork blends into the field and switches from the more menu ([d44e3fd](https://github.com/My-Name-Is-Jeff/vitrine/commit/d44e3fda83c44d151b5825c082eaa6be1dbdb835))
* animated artwork has an ordered list of sources, like the lyrics ([fa58ad4](https://github.com/My-Name-Is-Jeff/vitrine/commit/fa58ad499f1fded810723feca095ceb90a03c729))
* animated player artwork follows playback and gives way to Spotify's video ([a2b6293](https://github.com/My-Name-Is-Jeff/vitrine/commit/a2b62937d2946d920fcdbd71287a4d310d2005e9))
* Appearance is a page of its own ([a08a787](https://github.com/My-Name-Is-Jeff/vitrine/commit/a08a787287b48c39c6cf877de2da1ed35154c7a1))
* Appearance lets you choose the app icon from a menu ([72dddcc](https://github.com/My-Name-Is-Jeff/vitrine/commit/72dddccb64d322f7cf195128a938476505dc3d00))
* Audio effects has presets and AutoEq headphone corrections ([f1cc608](https://github.com/My-Name-Is-Jeff/vitrine/commit/f1cc608346f146f805aa2177f93d9d77954b219b))
* below iOS 26 the Lock screen page says that Full-screen artwork needs iOS 26 ([7984aef](https://github.com/My-Name-Is-Jeff/vitrine/commit/7984aef472b3397c39843f96c5e65c6d133b0399))
* Connect finds speakers on the Wi-Fi without the multicast entitlement ([e6de8df](https://github.com/My-Name-Is-Jeff/vitrine/commit/e6de8df1fc31fd92714b4257823fe8c059db201f))
* Control Center and lock screen controls run Like, Karaoke and the timer ([a6ae152](https://github.com/My-Name-Is-Jeff/vitrine/commit/a6ae15204594d5899ed66300a9effa123de1d33b))
* Edit info changes a local file's title, artist, album and cover ([d9d6e0f](https://github.com/My-Name-Is-Jeff/vitrine/commit/d9d6e0f3add0c216b180fa55d3533e6e52e24aa5))
* every lyrics source is on by default, in a set order ([8c727dd](https://github.com/My-Name-Is-Jeff/vitrine/commit/8c727ddd62d8b24406ab53808d0106a032e80547))
* Font imports a custom font file from Files ([2472954](https://github.com/My-Name-Is-Jeff/vitrine/commit/2472954dbf08aada1ab4a9c045c0790365cf973c))
* Font offers iOS families and imports a whole family from Files ([1ee10bf](https://github.com/My-Name-Is-Jeff/vitrine/commit/1ee10bf5dd72a22eff92a844fb37940a9f01ce7e))
* holding either side of the cover plays faster until your finger lifts ([9e62178](https://github.com/My-Name-Is-Jeff/vitrine/commit/9e62178d71f20b2e2df3467f05033155e8b97663))
* import LRC files for local and Spotify tracks under either look ([82cd8d1](https://github.com/My-Name-Is-Jeff/vitrine/commit/82cd8d1e26899ed485b87a5ba8304c7dda622a15))
* Import reads settings exported by the earlier tweak under their own names ([d76eec6](https://github.com/My-Name-Is-Jeff/vitrine/commit/d76eec66491e1970563faee8bd3a6521048afff6))
* iOS Music Haptics keeps playing in the background and on the lock screen ([7991028](https://github.com/My-Name-Is-Jeff/vitrine/commit/79910289e0c4c0f14500ab091cc108807360b00c))
* Karaoke turns a song's vocals down from the lyrics or its own page ([f2b936d](https://github.com/My-Name-Is-Jeff/vitrine/commit/f2b936d529865ad9574cfa79823f0d82d7bb8a04))
* Karaoke uses one voice model on the Neural Engine and CPU ([b8a50bb](https://github.com/My-Name-Is-Jeff/vitrine/commit/b8a50bb8e3d80e8b177fb91832c82dc84ed1ed6a))
* links you copy or share lose Spotify's tracking ([300c260](https://github.com/My-Name-Is-Jeff/vitrine/commit/300c260986794c14e5d2feb0e5623a1f67e17a04))
* Listening stats shows your top tracks, artists and albums over time ([2db666e](https://github.com/My-Name-Is-Jeff/vitrine/commit/2db666e274c65248229aaf89047ad38202bb3dcb))
* Live Activity has a small layout on Apple Watch and CarPlay from iOS 18 ([b302e22](https://github.com/My-Name-Is-Jeff/vitrine/commit/b302e22f21036c4b45ad5af8cd495c2a882f535e))
* local files get lyrics in the redesigned player ([6ef6b05](https://github.com/My-Name-Is-Jeff/vitrine/commit/6ef6b054f64cd1171ef8850a93a9ad1a5efdb70d))
* lyrics take Musixmatch's community translations, whichever source the lines came from ([88e885b](https://github.com/My-Name-Is-Jeff/vitrine/commit/88e885bd1b20cb2e8309d73e1438e962e2954b34))
* Lyrics Timing delays lines for Bluetooth headphones ([c8f92cb](https://github.com/My-Name-Is-Jeff/vitrine/commit/c8f92cb5004b2a00e1002a6002a2c19e70b20e8f))
* lyrics translate into any language with your own Gemini key ([3655791](https://github.com/My-Name-Is-Jeff/vitrine/commit/3655791803e0a02c4dbcee15a5d3ec5e397ebf28))
* Mod Settings groups its rows by purpose with Redesigned UI first ([4bc6e4b](https://github.com/My-Name-Is-Jeff/vitrine/commit/4bc6e4b6b3e590b0f7f13287b21c371b5160910a))
* Mod Settings lays its pages out in cards like system Settings ([bd6e585](https://github.com/My-Name-Is-Jeff/vitrine/commit/bd6e585abc937896e6e6bcf680d6f90ec141bca6))
* Mod Settings says until when the install is signed ([8ca06b9](https://github.com/My-Name-Is-Jeff/vitrine/commit/8ca06b958d34471b1916bffcc6d5d68c20fe445a))
* Mod Settings warns about another tweak or an incompatible Spotify version ([bf22f0f](https://github.com/My-Name-Is-Jeff/vitrine/commit/bf22f0f3a360ec642c58fbd3b37caa0fc3a3b597))
* Music Haptics and In the Background are separate switches with setup guidance ([a32da48](https://github.com/My-Name-Is-Jeff/vitrine/commit/a32da48826a13d21e60bd9b0eef801a6be3a198e))
* Music Haptics plays generated taps and iOS's exact recording ([abcbaed](https://github.com/My-Name-Is-Jeff/vitrine/commit/abcbaed93889910cab4ed8a9f388843118c49645))
* one font applies throughout the app under either look ([b006850](https://github.com/My-Name-Is-Jeff/vitrine/commit/b006850848d4532bfddffc97b3c21cc9282763ac))
* Pitch follows speed plays a song faster and higher together ([5c6d4c9](https://github.com/My-Name-Is-Jeff/vitrine/commit/5c6d4c9246a5cf439234d58e55673fd036c5ce36))
* QQ Music and KuGou provide lyrics for Chinese and other Asian songs ([5cee1d6](https://github.com/My-Name-Is-Jeff/vitrine/commit/5cee1d6f7ef9ff6b77269e34f973c1ad5ea1dc17))
* Romanized lyrics shows lines in other alphabets again in Latin letters ([079dccf](https://github.com/My-Name-Is-Jeff/vitrine/commit/079dccf56f5a07e227572bec0b0d54d99dffa7f4))
* save on someone else's playlist turns into download once it is saved ([aef453e](https://github.com/My-Name-Is-Jeff/vitrine/commit/aef453e8424b68ad7d43421d465d74c60c07c98c))
* Siri, Shortcuts and the Action button run Like, Karaoke and playback ([3cfbd33](https://github.com/My-Name-Is-Jeff/vitrine/commit/3cfbd33de37fddd05f0814e386214cdce0e720c6))
* Spatial voice keeps the singer in front as your head turns ([0ba2d5d](https://github.com/My-Name-Is-Jeff/vitrine/commit/0ba2d5d3ea5fa6177840ab01e3332582b9ae074b))
* Spicy Lyrics returns timed lines and translations with your own key ([6bd497d](https://github.com/My-Name-Is-Jeff/vitrine/commit/6bd497dfa5b6a62e408a0568d6f80e78ccdc1807))
* Spicy Lyrics supports publishable keys, pronunciations and linked credits ([67f7431](https://github.com/My-Name-Is-Jeff/vitrine/commit/67f74313c165009aa089bf2c4e990c61a189d3cd))
* Split tabs sets chosen tabs apart at the right end of the bar ([06d5f8b](https://github.com/My-Name-Is-Jeff/vitrine/commit/06d5f8b9402f41fbdc84190834d832095b6f7d07))
* Spotify's own sleep timer follows the fade-out choice ([f28d381](https://github.com/My-Name-Is-Jeff/vitrine/commit/f28d3817c9826c9718364a0508b39be0f4e9b48d))
* Spotify's sound can be turned down by a gain of the mod's own ([c53ee7c](https://github.com/My-Name-Is-Jeff/vitrine/commit/c53ee7c50f754d3268ca79000992755c81a53aa2))
* Switch to video can be hidden from the player, under either look ([3b39089](https://github.com/My-Name-Is-Jeff/vitrine/commit/3b390896e602e276bcb3be9eb2cff55b2a98733d))
* the ad, upsell and Premium switches return with their license credit ([d8553be](https://github.com/My-Name-Is-Jeff/vitrine/commit/d8553beaccc7f9b2f58689053b75d33ef8533956))
* the glass welcome tour offers the redesign below iOS 26 with a warning ([21d433d](https://github.com/My-Name-Is-Jeff/vitrine/commit/21d433d5f200dbc869ed790cfa8f3437d63f23bb))
* the Karaoke page shows the song, its state and live vocal levels ([3010e92](https://github.com/My-Name-Is-Jeff/vitrine/commit/3010e922b7f9e257a02b233b0bd684ede333fd20))
* the Live Activity carries the cover's color, progress and translated lyrics ([c60198e](https://github.com/My-Name-Is-Jeff/vitrine/commit/c60198ec755a9bc65fcec7644ef191ff14632f87))
* the Live Activity page shows a preview of the card and has more options ([71c4ac6](https://github.com/My-Name-Is-Jeff/vitrine/commit/71c4ac6798dc4cb3aed9b701239bc14a35444b5c))
* the Live Activity shows the cover, and its lyrics get a Translations switch and a Text size of their own ([cee7b96](https://github.com/My-Name-Is-Jeff/vitrine/commit/cee7b963d9853b9fbec433019cff271bf0f327b8))
* the lock screen accepts Canvas in its own shape and from later reports ([95ba579](https://github.com/My-Name-Is-Jeff/vitrine/commit/95ba579f5a81519836279a134813ac8812f55609))
* the lock screen animates every song even without moving artwork ([90ec0dc](https://github.com/My-Name-Is-Jeff/vitrine/commit/90ec0dcc6c99347a555a93cd2c1867d4b9852931))
* the lock screen plays Canvas or an animated album cover ([ffe92a9](https://github.com/My-Name-Is-Jeff/vitrine/commit/ffe92a948f8ee8a05d93cf00c068477a21c714d6))
* the lock screen shows each lyrics line as still or animated artwork ([cd5b5d9](https://github.com/My-Name-Is-Jeff/vitrine/commit/cd5b5d9bd311a2e5e448158c91c96882af23e2ee))
* the lyric meanings sheet is a card that can be pulled down in landscape lyrics ([1ac0eaf](https://github.com/My-Name-Is-Jeff/vitrine/commit/1ac0eaf5fd9dc7afb6c6924d53bdbd244fb4c95e))
* the Lyrics page previews its styles and opens their sliders in glass ([17e27c3](https://github.com/My-Name-Is-Jeff/vitrine/commit/17e27c3ae6dfd317d6e3cc10f7b671bb5368eeb3))
* the Now playing page has the Low Data Mode switch for animated artwork ([678e730](https://github.com/My-Name-Is-Jeff/vitrine/commit/678e730e047186cef9ed512d01382944269a0285))
* the owner's and the artist's picture sit beside their names on playlist and album pages ([91a314a](https://github.com/My-Name-Is-Jeff/vitrine/commit/91a314a67af40f73c3ea05acc33626ea58dc5310))
* the pages fade to half black under the redesign's tab bar and now playing bar ([0eb5bf1](https://github.com/My-Name-Is-Jeff/vitrine/commit/0eb5bf14ebdaeab1a61ab392f6d4c6ce8016866d))
* the Player page previews backgrounds and changes them in one tap ([5fd267c](https://github.com/My-Name-Is-Jeff/vitrine/commit/5fd267cd30313cc9c51d65844ed91e83d1c06e3f))
* the Player preview remembers the last song while nothing plays ([044d513](https://github.com/My-Name-Is-Jeff/vitrine/commit/044d51369c11a2e5c0268276d958b2d34cbe9732))
* the player's and pinned pages' more button opens the system menu ([8464e29](https://github.com/My-Name-Is-Jeff/vitrine/commit/8464e29634b39e3f9e945c89954c7611fcd713fb))
* the player's header buttons wear glass circles that press under a finger ([d5c3067](https://github.com/My-Name-Is-Jeff/vitrine/commit/d5c30674768ec35ddcf30267462755eaf59a34cc))
* the player's lyrics turn with the phone onto a landscape screen ([e1c821a](https://github.com/My-Name-Is-Jeff/vitrine/commit/e1c821a11e52ddf4c1053cf985251fdbd7fdaaae))
* the redesigned album page plays animated covers ([1bb2e71](https://github.com/My-Name-Is-Jeff/vitrine/commit/1bb2e7132ea1eaa33861fe70d9eacdc2f71c7c06))
* the redesigned artist page shows logos from Apple Music ([2e1e252](https://github.com/My-Name-Is-Jeff/vitrine/commit/2e1e25242ba46aaa734546ebc213e31002a107b7))
* the redesigned player also opens for Spotify Free accounts ([01eeba1](https://github.com/My-Name-Is-Jeff/vitrine/commit/01eeba1c803c9759647c070fb79749c6ed3333f6))
* the redesigned player offers Fluid and Animated backgrounds ([882765d](https://github.com/My-Name-Is-Jeff/vitrine/commit/882765da6bacb77ebc827fb5482321310bc715f0))
* the redesigned player's lyrics fill the screen while left alone ([60335bb](https://github.com/My-Name-Is-Jeff/vitrine/commit/60335bb9244c58024425d3c036f912b8fa521e13))
* the redesigned playlist, album and artist pages come in whole ([8667f4d](https://github.com/My-Name-Is-Jeff/vitrine/commit/8667f4ddc130fd3c5516c92af1cc7a217569823e))
* the sleep timer fades out by your choice and can stop at album end ([32f0f13](https://github.com/My-Name-Is-Jeff/vitrine/commit/32f0f13798c738a948bed5a38fa9849554ee0357))
* the sung word glows in the redesign's lyrics, more the longer it is held ([bd38aa8](https://github.com/My-Name-Is-Jeff/vitrine/commit/bd38aa8be5094cc0c3a920811e56c24ef7bf98ea))
* the tab bar and now playing card minimize together and return at a tap ([521fa9e](https://github.com/My-Name-Is-Jeff/vitrine/commit/521fa9ed72db904ea605222facc44bfb3abb72f4))
* the Tab bar page previews the bar and edits your added tabs ([59b045d](https://github.com/My-Name-Is-Jeff/vitrine/commit/59b045d014c826e7f1ac393550546ffc0511cb9e))
* Updates offers Vitrine releases and lets release builds include betas ([b9b1f5f](https://github.com/My-Name-Is-Jeff/vitrine/commit/b9b1f5fe3ccadbdcbb8405adeec9e40245ddbea8))
* Vibrations previews each tap on rings that ripple ([32e5e25](https://github.com/My-Name-Is-Jeff/vitrine/commit/32e5e25e2e10134132d85bb398a7919391fe5ef3))
* Vitrine has its own app icon ([5d86e6e](https://github.com/My-Name-Is-Jeff/vitrine/commit/5d86e6e82a61b6aa8ff83178d483277efd105c02))


### Fixes

* a local file's own cover replaces the placeholder in the player ([3d55b1b](https://github.com/My-Name-Is-Jeff/vitrine/commit/3d55b1b89bae9c2d3d585466d3e64d59dbfcd745))
* a long settings value no longer runs off the left of the screen ([c3b0975](https://github.com/My-Name-Is-Jeff/vitrine/commit/c3b097558c561237647ce5f3f33c965a17a71b85))
* a paused cover keeps its size while the redesigned player opens and closes ([c44cb24](https://github.com/My-Name-Is-Jeff/vitrine/commit/c44cb24de9ab944245fcf78807b2683fa27c5d7d))
* a redesigned playlist, album or artist page takes the cover's main color ([e0f721e](https://github.com/My-Name-Is-Jeff/vitrine/commit/e0f721eaf57c46c45e4960bdb0d6aa4a670e8e43))
* a scrub of the native player's progress bar no longer closes the player ([ec835d3](https://github.com/My-Name-Is-Jeff/vitrine/commit/ec835d3ff7a82c6eb725c5ba4d51219f50ff8298))
* a scrub of the redesigned player's progress bar no longer closes the player ([821541b](https://github.com/My-Name-Is-Jeff/vitrine/commit/821541b4fec7193cf1d167f3ac93647a55819c6c))
* a settings section whose rows all hide takes its heading and note with it ([1239d0a](https://github.com/My-Name-Is-Jeff/vitrine/commit/1239d0ab3fdadec072dc2b390151fd7541665587))
* a stuck Live Activity update no longer freezes the card ([1215958](https://github.com/My-Name-Is-Jeff/vitrine/commit/12159583b3098b2dabf3a7ec84d9ab35d4599da2))
* a tapped lyrics line glides into place at once, and lines scrolled by hand keep their room ([d66f514](https://github.com/My-Name-Is-Jeff/vitrine/commit/d66f514e943bc41923c5f828da6dcc8da2e61969))
* AirPods gestures stop listening on Cancel and hide Forget until learned ([083bbaa](https://github.com/My-Name-Is-Jeff/vitrine/commit/083bbaa0b5f3c439bab2cd00ccbeef9c96e59e34))
* album cards and the playlist recommendations heading sit on the field ([6010e39](https://github.com/My-Name-Is-Jeff/vitrine/commit/6010e3910c635524bcec8b09945bca9ef2b3c12b))
* an artist logo fades across from its name ([f40c245](https://github.com/My-Name-Is-Jeff/vitrine/commit/f40c24504d7f10a68756766a0054092d2db4a082))
* Animated artwork crosses over with the cover and holds Fluid still ([ba2c8b0](https://github.com/My-Name-Is-Jeff/vitrine/commit/ba2c8b037af9842cf7191524d221a0b8d37c70fb))
* Apple Music lookups back off and match albums without edition suffixes ([6c9ac32](https://github.com/My-Name-Is-Jeff/vitrine/commit/6c9ac32b13a0e9d67fc4981d62dc11c719ad5e81))
* each of Spotify's output units keeps its own mixer, clock and format ([8ce79fa](https://github.com/My-Name-Is-Jeff/vitrine/commit/8ce79faa275db946861e9650e56d777ed39f3e50))
* flag overrides do less work on the main thread at launch ([eca0e47](https://github.com/My-Name-Is-Jeff/vitrine/commit/eca0e476c7a3450f891d5862737ff86213b2faaa))
* Gemini fills partial translations and explains failures ([353785f](https://github.com/My-Name-Is-Jeff/vitrine/commit/353785fbb52005a9fcdfae209ee1cd2848b1d7e9))
* immersive lyrics restore controls promptly and wait for slow sources ([e96b763](https://github.com/My-Name-Is-Jeff/vitrine/commit/e96b76324923430fe22b90bc285b812cfa9a12ac))
* immersive lyrics wait for sheets and keep their clock and Karaoke mic ([eaa205f](https://github.com/My-Name-Is-Jeff/vitrine/commit/eaa205f689f5ed25ef43e74337c542f9699c8d5d))
* long Thai lyrics lines wrap between their words ([2898c0f](https://github.com/My-Name-Is-Jeff/vitrine/commit/2898c0f4a941189f6186f5ded34b6a2ee0cf4602))
* lyrics fade out above the credit and the mic instead of running under them ([701b4a1](https://github.com/My-Name-Is-Jeff/vitrine/commit/701b4a1049add726c7d03419801ab6622617ffb8))
* lyrics follow track changes while Spotify is in the background ([d859e5a](https://github.com/My-Name-Is-Jeff/vitrine/commit/d859e5a2a3fba99d2825e44c38b41a21bbf9a804))
* Lyrics groups translation and line meanings apart from Display ([40e137a](https://github.com/My-Name-Is-Jeff/vitrine/commit/40e137a0b9036aa12ad35180292060d8af29a363))
* lyrics read as whole lines and their source stays legible ([da11176](https://github.com/My-Name-Is-Jeff/vitrine/commit/da1117635490f12ec80217fc6f2cb32274e34186))
* player artwork retries failed clips, respects motion settings and stays readable ([8694230](https://github.com/My-Name-Is-Jeff/vitrine/commit/869423035933bc4625abf56aef212420c574b21b))
* settings text grows with Dynamic Type and accent controls keep their contrast ([4ec81a0](https://github.com/My-Name-Is-Jeff/vitrine/commit/4ec81a0069a8c23d38ea7a41fc373418c60fdd2d))
* settings use compact Spotify text with tiles and values only where needed ([76164b5](https://github.com/My-Name-Is-Jeff/vitrine/commit/76164b570d4d4b8cadb62ca3b0e8ba5cf3141d7a))
* speed and pitch does not pull Spotify's mixer twice after a failed render ([f0df3a8](https://github.com/My-Name-Is-Jeff/vitrine/commit/f0df3a811f1d1f3f461665f1099cf65cdb488826))
* Speed and pitch makes its unit again when the output's format changes while it runs ([0d46ab7](https://github.com/My-Name-Is-Jeff/vitrine/commit/0d46ab75ee8029bc834c41a8f76fe5af7bd5c8af))
* Speed and pitch stays out of the sleep timer and other sheets the player opens ([dde2ff5](https://github.com/My-Name-Is-Jeff/vitrine/commit/dde2ff513544de81c3bc6530e53ca76e3dc87001))
* Spotify no longer freezes after launch when EeveeSpotify is injected with its own lyrics on ([a07186b](https://github.com/My-Name-Is-Jeff/vitrine/commit/a07186be91d23727caf8e310bd74542178f94838))
* Spotify no longer hangs at launch on a settings write ([8dbfb07](https://github.com/My-Name-Is-Jeff/vitrine/commit/8dbfb07425cb9e2820924cde523b470e2f22a8e9))
* synced lyrics whose lines go back in time are read in time order ([ffd703e](https://github.com/My-Name-Is-Jeff/vitrine/commit/ffd703ebc360bfb4b428b7d76cabcd7a1ffc4c97))
* the Gemini key prompt explains sharing and the meanings sheet uses glass ([aa056fd](https://github.com/My-Name-Is-Jeff/vitrine/commit/aa056fdc1445f00c6e209c741640bf40b4127904))
* the Live Activity ends when Spotify is swiped away, and a launch ends one left over ([8157d51](https://github.com/My-Name-Is-Jeff/vitrine/commit/8157d51383fd0e56f0ce854b1b54f4b003953e78))
* the Live Activity names its controls for VoiceOver and gives the chips more room ([2299d9f](https://github.com/My-Name-Is-Jeff/vitrine/commit/2299d9f8514a810e9a66074b800cab0e4272ddec))
* the Lock screen widget page keeps only the like and dislike buttons' flag ([90ce63c](https://github.com/My-Name-Is-Jeff/vitrine/commit/90ce63cbac020f7bbfffaff2e62bc8c91e1dcdc2))
* the lock screen's progress bar no longer jumps back when lock screen lyrics let a line go ([57c099f](https://github.com/My-Name-Is-Jeff/vitrine/commit/57c099feb443883302c342de572d4c4193dfeb4b))
* the minimized bar keeps tab names whole and restores both bars at a tap ([e6141da](https://github.com/My-Name-Is-Jeff/vitrine/commit/e6141dad8c0be375644dc1a1cfbb0322d0963816))
* the Mod Settings row stays in the drawer and settings list ([396bf8f](https://github.com/My-Name-Is-Jeff/vitrine/commit/396bf8fef20b90affa5c0063fcf9fe3a34cbb982))
* the native player's cover fills the room a hidden lyric preview left ([84af91e](https://github.com/My-Name-Is-Jeff/vitrine/commit/84af91e99248c6d712312240740ee8aff5c5223b))
* the now playing bar's glass stays on the track in a Jam, and the Jam strip gets its own pane ([33289e3](https://github.com/My-Name-Is-Jeff/vitrine/commit/33289e326ae88ef55d5f2eebef56ce4c0326e83e))
* the Player preview loads the playing track's clip when the player has none ([1bbbd66](https://github.com/My-Name-Is-Jeff/vitrine/commit/1bbbd66115e24123fccc65c41101e45dd2fafd64))
* the player's device glyph stays centered and takes only its own touches ([c86b8cc](https://github.com/My-Name-Is-Jeff/vitrine/commit/c86b8ccfe490491efad317120df868f2693443d6))
* the player's more menu opens on a finger's touch and runs each pick at once ([ef03e25](https://github.com/My-Name-Is-Jeff/vitrine/commit/ef03e254777f1fdf9b02386d38c19e5964c64ba7))
* the playlist ⋯ sheet reads Mix off the curation row on screen ([7cafcb5](https://github.com/My-Name-Is-Jeff/vitrine/commit/7cafcb5f48adf1488b0db4b42251996d06ad4a96))
* the redesigned player's cover fills the room the lyric preview left ([9b4d122](https://github.com/My-Name-Is-Jeff/vitrine/commit/9b4d1225293eed539ff74195bb1ac81994a7cabe))
* the redesigned player's footer hides the "From &lt;friend&gt;" chip ([24be95e](https://github.com/My-Name-Is-Jeff/vitrine/commit/24be95ea9d42da80febf906500964300452cf0c5))

## [0.21.1](https://github.com/skopevoj/spoti.pw/compare/v0.21.0...v0.21.1) (2026-09-21)


### Features

* a replayed welcome tour brings the donate sheet too ([7ddf0bf](https://github.com/skopevoj/spoti.pw/commit/7ddf0bf93d6f45faed74b9751ece758521bbf0a8))
* offer the donate sheet after the first tour ([cb7bf69](https://github.com/skopevoj/spoti.pw/commit/cb7bf69db0d3582c8d77aaa52ac0d0c5e830190b))
* support the project on Ko-fi ([b796643](https://github.com/skopevoj/spoti.pw/commit/b796643a5220c36cd556070d6279cb5fe05d7d45))


### Fixes

* Recents with Block telemetry on, Spoof Premium with a 304, lyrics cache eviction, protobuf length overflow, Set rule types, Live Activity update order ([4b21bed](https://github.com/skopevoj/spoti.pw/commit/4b21bed034953c9786521101da9f96197f949b90))
* trim the Lyrics settings page ([76b8577](https://github.com/skopevoj/spoti.pw/commit/76b85776d1b6c4306ade9f2c84cd8039cbae4b55))
* trim the Mod Settings descriptions ([79572ae](https://github.com/skopevoj/spoti.pw/commit/79572ae06b2a606f69d8314d87d57d302e1d0999))


### Chores

* release 0.21.1 ([f864787](https://github.com/skopevoj/spoti.pw/commit/f864787a474ac6225d99bebd4e67d312e0136ab8))

## [0.21.0](https://github.com/skopevoj/spoti.pw/compare/v0.20.0...v0.21.0) (2026-09-21)


### Features

* add check update endpoint ([f2a163c](https://github.com/skopevoj/spoti.pw/commit/f2a163cde6c95fa613baeeb652ec1de19bc14236))
* line-timed lyrics light line by line, plain lyrics show unsynced ([#61](https://github.com/skopevoj/spoti.pw/issues/61)) ([fa0ae4f](https://github.com/skopevoj/spoti.pw/commit/fa0ae4f02746c6312a7fad4cbcca8aeb4b2f50a2))
* the download button shows waiting, progress and downloaded, and shuffle is white when off ([#65](https://github.com/skopevoj/spoti.pw/issues/65)) ([f8d0e43](https://github.com/skopevoj/spoti.pw/commit/f8d0e433b39a2912128a169b09f5fd82474a12f6))


### Fixes

* a navbar tab opens its page instead of "can't open this type of link" ([#66](https://github.com/skopevoj/spoti.pw/issues/66)) ([b2288b3](https://github.com/skopevoj/spoti.pw/commit/b2288b320ca635744d0d52a712efd1e1ed6cba53))
* a playlist with the Mix feature on shows its picture instead of a black header ([59b8299](https://github.com/skopevoj/spoti.pw/commit/59b82990d17f044a1b98476d0927a5f3ea1811c7))
* an artist, album or playlist opened for the first time fills its hero when the picture lands ([1eb52fb](https://github.com/skopevoj/spoti.pw/commit/1eb52fb8f546c8563d0c4fba8e39455d9fe1e99d))
* artisti skip performance optimizations ([96bad59](https://github.com/skopevoj/spoti.pw/commit/96bad59eec5dfc397c760af26e602c2cb9d1977a))
* nothing of the mod ticks against a screen that is off ([0685135](https://github.com/skopevoj/spoti.pw/commit/0685135d669fb6709105f338859c78df56c0590d))
* rename auto update ([355b087](https://github.com/skopevoj/spoti.pw/commit/355b087b85fe61eec5a5872b9d6af28257a1c9a3))
* rename built ipa from workflow ([4e0292d](https://github.com/skopevoj/spoti.pw/commit/4e0292dbd882cd1cf4fb01de56d333089beae694))
* Sort and Mix are on the ⋯ sheet the first time it opens ([def7470](https://github.com/skopevoj/spoti.pw/commit/def7470a3428ab7b6193581048ae8d6e6f33edd8))
* the ⋯ menu's Speed and pitch row is white from its first frame ([#68](https://github.com/skopevoj/spoti.pw/issues/68)) ([ee97535](https://github.com/skopevoj/spoti.pw/commit/ee97535e0e2d1308783fda2650e489751a0ec8cf))
* the library sorts again, the entity pages keep their ⋯, and a creator opens from the line that names them ([7af6610](https://github.com/skopevoj/spoti.pw/commit/7af66109391860a53779ca8f829d8c0027935392))
* the player's background follows the playing track, and moves in its colours ([#58](https://github.com/skopevoj/spoti.pw/issues/58), [#59](https://github.com/skopevoj/spoti.pw/issues/59)) ([a70fe1a](https://github.com/skopevoj/spoti.pw/commit/a70fe1a01d30ae2ca7d6d6de40deda89788011a3))
* the player's lyrics, connect and queue row sits lower ([#54](https://github.com/skopevoj/spoti.pw/issues/54)) ([7b3308a](https://github.com/skopevoj/spoti.pw/commit/7b3308a22d48f3dd025c76980fadb5de4f98b337))

## [0.20.0](https://github.com/skopevoj/spoti.pw/compare/v0.19.0...v0.20.0) (2026-09-20)


### Features

* a release newer than the build says so on its own, a few seconds after Spotify comes up ([cf29254](https://github.com/skopevoj/spoti.pw/commit/cf292542ccfcc0ef15d63d49433742d1077eb029))
* Audio effects in Mod Settings, JamesDSP's switch and a card per effect with its sliders, curve or file library ([e41002b](https://github.com/skopevoj/spoti.pw/commit/e41002b1aec18466c6aafe257b3bcfd495ce9152))
* JamesDSP's effects on everything Spotify plays, run on each buffer its output unit finishes ([546245e](https://github.com/skopevoj/spoti.pw/commit/546245ee73073009ac89da0571e4d66272a912bc))
* lyrics sung at once lit together, dots through an instrumental break, and a line's pronunciation and translation ([669a0a5](https://github.com/skopevoj/spoti.pw/commit/669a0a5dbc0ce48397f36a8c319e0e99f0e62caf))
* Spicy Lyrics as a lyrics source, matched by Spotify's track id and timed to the syllable ([1d28754](https://github.com/skopevoj/spoti.pw/commit/1d28754aa19252800627acab4e98900a0403740d))
* the redesign is offered only on iOS 26, and what does not need its glass works under both looks ([1bbfca2](https://github.com/skopevoj/spoti.pw/commit/1bbfca2235187d9dfb13bc3cf085f7b5e070cc24))
* the Updates page, the changelog of every release newer than the build, read from the repo's GitHub Releases ([bca0efe](https://github.com/skopevoj/spoti.pw/commit/bca0efeb77e55544d694f8971e7a305d0e011add))
* Vibrations settings, a strength for the controls' taps and for Music Haptics, and what Music Haptics follows ([94058a0](https://github.com/skopevoj/spoti.pw/commit/94058a06536f8ca3a21d3d7a920564b0bfc489c0))


### Fixes

* a playlist Spotify makes shows its picture again instead of a black hero ([419d9dd](https://github.com/skopevoj/spoti.pw/commit/419d9ddb41f775d377efb5610496d461106ade9e))
* lyrics in right-to-left scripts sit against the right edge and are sung from the right, on the lyrics page and in the Live Activity ([61bd8ee](https://github.com/skopevoj/spoti.pw/commit/61bd8eedc90368a1bddecbf1f54e5381de6c8af2))
* Spicy Lyrics gives its word timing now the request carries the desktop client's identity ([c3d3047](https://github.com/skopevoj/spoti.pw/commit/c3d3047fc025264ed823d9a1aa0e9a5bec41d1a6))
* Spicy Lyrics gives its word timing now the request carries the desktop client's identity ([61febbe](https://github.com/skopevoj/spoti.pw/commit/61febbec110d351efd718e1a999f1e4b6bf28dbf))
* the add to library button shows the first time an album or playlist opens ([4ae246f](https://github.com/skopevoj/spoti.pw/commit/4ae246fb58d1b8ec1fd42cdc081690090ed798c1))
* the episode page and the playlist's Recommended songs no longer paint black bands over the page colour ([2edcb6c](https://github.com/skopevoj/spoti.pw/commit/2edcb6cede3b8d1d4868d92688189a9a7082b19f))
* the library's header buttons no longer land on its title when the page first opens ([4e5c576](https://github.com/skopevoj/spoti.pw/commit/4e5c57669c12a28a654b13bd641b5ba9d67c96c7))
* the now playing bar stays clear of the tab bar on a phone with a home button and under Offline or Private Session ([927b1c6](https://github.com/skopevoj/spoti.pw/commit/927b1c6a4b9229117e66150367b9f489448b47fc))
* the tab bar, the now playing bar and the mod's glass stay dark when the phone is in light mode ([1b83288](https://github.com/skopevoj/spoti.pw/commit/1b832882485d7f1fe0d50bd005f7a706ac969f8e))

## [0.19.0](https://github.com/skopevoj/spoti.pw/compare/v0.18.0...v0.19.0) (2026-09-18)


### Features

* albums and singles get the playlist's header, the Kit's own view over Spotify's blanked column ([307ba51](https://github.com/skopevoj/spoti.pw/commit/307ba514564ff481b4f1084cc6e43b4927c34400))
* the artist page gets the playlist's and album's header and loses its videos and tab strip ([57a2833](https://github.com/skopevoj/spoti.pw/commit/57a28330325c3e8f29e44c7274db85c31d90e832))
* the player grows out of the now playing bar's card and the cover flies out of its artwork, the way the Music app opens its player ([9eebe8d](https://github.com/skopevoj/spoti.pw/commit/9eebe8d8912902c0d4d1848dcfe2ba8413ec6dcd))
* the playlist header is the redesign's own, laid out like the Music app's, fed by the page's view model ([986c35d](https://github.com/skopevoj/spoti.pw/commit/986c35d29df3e8c095b76d3ac441b7a2c1aa6577))


### Fixes

* a lyrics walk that lost a request to a failure is not kept as "no lyrics" for the session ([4814a50](https://github.com/skopevoj/spoti.pw/commit/4814a506920b9ac3595e2b1dfd202db7a941ddb0))
* the artist page opens again, with more left in Spotify's row and drawn by the redesign in the top corner ([48b7eba](https://github.com/skopevoj/spoti.pw/commit/48b7ebaaf212de1d69fe45f567b8cb938119e99a))
* the artist page's liked row, carousels and See more fade no longer paint black bands over its colour ([1349340](https://github.com/skopevoj/spoti.pw/commit/134934027f7d66eb0478551114f6093dfaa5eb50))
* the home screen widget shows what is playing again, Spotify's App Groups moved into one the re-signed IPA has ([4b63f35](https://github.com/skopevoj/spoti.pw/commit/4b63f3599eb55efccd37d0e5162dd4c13d4e355a))
* the now playing bar and the tab bar keep their glass while the player closes, live glass behind Spotify's rendered stand-ins ([f1d184d](https://github.com/skopevoj/spoti.pw/commit/f1d184d416d4b7d337af643cb10c1c7d9f207ebc))

## [0.18.0](https://github.com/skopevoj/spoti.pw/compare/v0.17.0...v0.18.0) (2026-09-18)


### Features

* add backup settings ([daaf445](https://github.com/skopevoj/spoti.pw/commit/daaf445de51e72cd54fd599b5773c6fe9bba3056))
* add live activity lyrics ([94360e9](https://github.com/skopevoj/spoti.pw/commit/94360e98f6c1b06ad96fa43fb4674ae2f84ffdc1))
* add LRCLIB as the floor under the other lyrics sources ([ab78945](https://github.com/skopevoj/spoti.pw/commit/ab78945ecc114e3057af446c9d233d3e8f54cd1b))
* add new record trees flag ([8bbdb6e](https://github.com/skopevoj/spoti.pw/commit/8bbdb6e4eb224df8a7835586848df642068450db))
* Apple Music style lyrics only in the redesign and always on there, the native karaoke copy gone, and AGENTS.md and CLAUDE.md for agents ([cc24a25](https://github.com/skopevoj/spoti.pw/commit/cc24a25e29eaee1b103ca4019747884d3b3793b3))
* block the ad card under the player and make crossfade and automix play ([55c3c60](https://github.com/skopevoj/spoti.pw/commit/55c3c60f7726e10e1e3bd3e5d0984b56c003e56a))
* declutter the album page and put its blurred cover behind the header ([f414321](https://github.com/skopevoj/spoti.pw/commit/f414321444edb8e8261429677c42560f420c93fd))
* declutter the artist page and fade its photo into a blur ([d169287](https://github.com/skopevoj/spoti.pw/commit/d1692876dcd2f7290cff6da4e5d4f46cb2560f10))
* Home's shortcut tiles hold their cover inset on a surface tinted faintly by it, instead of the stretched blur ([3de8ea1](https://github.com/skopevoj/spoti.pw/commit/3de8ea1431ebca3243c72a282108c829dfadcb71))
* lyrics from a list of sources you put in order, and the word timing CJK always had ([e0e0076](https://github.com/skopevoj/spoti.pw/commit/e0e0076609927a44f9886c4fd07554eda844a297))
* lyrics from Musixmatch, with word timing from NetEase ([f640a2f](https://github.com/skopevoj/spoti.pw/commit/f640a2fd180b557bfe79f2663ed73cdcf70b0733))
* lyrics from the sources for tracks Spotify has none for ([11e6536](https://github.com/skopevoj/spoti.pw/commit/11e6536a42f83fc5fef6eb0052aff489afbcc5a4))
* navbar hide labels ([d4ebbd0](https://github.com/skopevoj/spoti.pw/commit/d4ebbd026879ba6e3a023576004f285bcbe6ba30))
* now playing hide device ([73f07e5](https://github.com/skopevoj/spoti.pw/commit/73f07e5652f9d8226458d4e8f304dc4938d31a0a))
* one Redesigned UI switch in place of Liquid Glass UI, glowing, with what it changes behind its info button ([2f8a8b8](https://github.com/skopevoj/spoti.pw/commit/2f8a8b81b54b3056ce887c17320bad14c3fc82f9))
* open Mod Settings by holding Home on the tab bar ([cd42edf](https://github.com/skopevoj/spoti.pw/commit/cd42edf49b5331292cf0594618770686a1b0c8de))
* pick the native or the redesigned player from tabs on the Player page, and drop the artist redesign ([21df22c](https://github.com/skopevoj/spoti.pw/commit/21df22cd6bbf223b51c83fd9912f29cb8b9ce0e8))
* put the blurred cover behind the playlist header ([c3039da](https://github.com/skopevoj/spoti.pw/commit/c3039dacf3b62c199c42a51b0528ba7c81a58619))
* put the sung line in the system now playing instead of a Live Activity ([0a75065](https://github.com/skopevoj/spoti.pw/commit/0a750651b5efd31c8944f28fdbf4c70eed08c479))
* record clean view trees screen by screen, each marked with the mod's settings ([98ba047](https://github.com/skopevoj/spoti.pw/commit/98ba047a5d71b791be5676202d9d6e7805fd9726))
* redesigned Home, decluttered to music on black, and a hang sampler for FLEX builds ([7168f76](https://github.com/skopevoj/spoti.pw/commit/7168f76919b6d0ee9a595060d59e869e190838f4))
* redesigned player and artist page behind their own switches (work in progress) ([bacc0df](https://github.com/skopevoj/spoti.pw/commit/bacc0df4be3a4f62689a3a9ca72b82b0919276ed))
* redesigned Search, the Browse page down to its categories on Liquid Glass tinted by their own colour ([e18311b](https://github.com/skopevoj/spoti.pw/commit/e18311b771520312b8631397809abb44c8c6c8cf))
* releases cut by Release Please with the .deb attached, and the … ([4f6fcdd](https://github.com/skopevoj/spoti.pw/commit/4f6fcdd16c82044463c065fcb4ed18e4a9c19bb3))
* releases cut by Release Please with the .deb attached, and the Updates row asks GitHub for the latest one ([349c5cf](https://github.com/skopevoj/spoti.pw/commit/349c5cf2c338fd58e44a248b2525608a932304c6))
* smooth the karaoke word sweep and lift ([dba0bcc](https://github.com/skopevoj/spoti.pw/commit/dba0bcc20971ef62754f833a5be4612f99af231e))
* soften the iOS 27 blur band under the top bar ([b7ca59e](https://github.com/skopevoj/spoti.pw/commit/b7ca59e275d5f9d40ec01dc99e0cde5085a904b6))
* speed and pitch sliders in the redesigned player's more menu, done on Spotify's audio between its mixer and its output ([c3fccc1](https://github.com/skopevoj/spoti.pw/commit/c3fccc1040f416f9f2b9a2faad4b806de1845c83))
* split Home & Library settings into Playlists, Library, Album and Artist pages ([927ed34](https://github.com/skopevoj/spoti.pw/commit/927ed34b6980e74da1b5e004e0a68469a3cc2cac))
* sweep the lyrics card under the player word by word too ([3dab9e9](https://github.com/skopevoj/spoti.pw/commit/3dab9e9a91bdd3cf071910d24937406a5800e3cf))
* the line being sung as a Live Activity in the redesign, on the lock screen and in the Dynamic Island ([900a64a](https://github.com/skopevoj/spoti.pw/commit/900a64ae5265c2142e32f66cb950ba9f02f8324e))
* the Live Activity on a page of its own, showing the lyrics, the queue or a control menu ([01111bb](https://github.com/skopevoj/spoti.pw/commit/01111bbf858171a4e9066ae37eede197f03c8f19))
* the lyrics in the redesigned player itself, the way the Music app shows them, and the player one screen that does not scroll ([d58d811](https://github.com/skopevoj/spoti.pw/commit/d58d811e58efc87f989940c9c4816e148e9dea06))
* the redesign always black with an accent colour of its own, and a restart offered when Redesigned UI flips ([8b43d26](https://github.com/skopevoj/spoti.pw/commit/8b43d264023c83693acbb8c8570075f63307d9ed))
* the redesigned album page, the Music app's layout laid over Spotify's own, and nothing under the tracks but the album itself ([dd8f4cd](https://github.com/skopevoj/spoti.pw/commit/dd8f4cdba7c319ecb33c3dfac8670b6e6daa64e2))
* the redesigned library, one large title and no filter pills over Spotify's own list ([63b5f12](https://github.com/skopevoj/spoti.pw/commit/63b5f12fc08f853dca157a9af49591290c2b3c4d))
* the redesigned playlist page, the Music app's layout laid over Spotify's own header ([87a8cd9](https://github.com/skopevoj/spoti.pw/commit/87a8cd92192c0dbfd6f9549a155404ea610b56df))
* the Redesigned UI switch shows its rainbow while off, and its ⓘ says in two lines what each look is ([b828ce1](https://github.com/skopevoj/spoti.pw/commit/b828ce138f90faef8ef04ecf6a883031aea26c3f))
* the welcome tour as a pick between the redesign and the legacy look, with Hold Home for settings ([083395b](https://github.com/skopevoj/spoti.pw/commit/083395b050f898bdb9f6a0e74f80a44915036340))
* the welcome tour down to one page, Redesigned UI offered switched on ([9dd74bf](https://github.com/skopevoj/spoti.pw/commit/9dd74bfa43f4554efb56f65e5954deb5db5e8d4c))
* the welcome tour warns the redesign is a beta, with a link to report bugs ([83b1fd3](https://github.com/skopevoj/spoti.pw/commit/83b1fd36dcfcff4bc26b72e11cf12efc1baca8ba))
* turn the redesigned player's play glyph at the tap, and keep the Player page's shared rows above the player tabs ([53ebda6](https://github.com/skopevoj/spoti.pw/commit/53ebda6959ef47e87dd454548edbe4aac5cb35f4))
* Vibrations in the redesign, taps for the player's controls and Music Haptics played along with the song ([387533d](https://github.com/skopevoj/spoti.pw/commit/387533dcdc60b68698c8b5ae1d860f77ac0a2a1e))


### Fixes

* clean up now playing settings ([ee23334](https://github.com/skopevoj/spoti.pw/commit/ee23334271e56214628bb6d504298d4a77684ca7))
* flashing hiding components ([2a74f83](https://github.com/skopevoj/spoti.pw/commit/2a74f83c3c90acb00d05a6375cec7d7aa8cadb03))
* gather App Intents protocols with the flag Xcode 26 swiftc accepts ([4d0328a](https://github.com/skopevoj/spoti.pw/commit/4d0328aa05bda5f8d2b235392dcd0ad40f17c8a4))
* Home's shelf headings held on Spotify's own label instead of a frame ([bbaaf50](https://github.com/skopevoj/spoti.pw/commit/bbaaf501f92a19c34f390f383195e079f826b486))
* keep the karaoke fade over the lines as the page scrolls ([7f4ea5d](https://github.com/skopevoj/spoti.pw/commit/7f4ea5d66cf337b9ca35b50d466bccefec0e2f68))
* Liked Songs laid out like a playlist, its title centred, Shuffle Play in the middle with its glyph, and no blue band as it scrolls ([b203f20](https://github.com/skopevoj/spoti.pw/commit/b203f20e9cd5463a029fba7064ad40dc64c13b90))
* pipeline issue ([1dd3070](https://github.com/skopevoj/spoti.pw/commit/1dd30701146ca52f3dda44a2d38ed397f88ada61))
* pipeline makelevel ([6895a4e](https://github.com/skopevoj/spoti.pw/commit/6895a4e19f3b895dc54b67bd1d361b2393a2ffa6))
* the album page's black band under the title as it scrolled, and its field taking Spotify's colour where Spotify has one ([8dc7a7f](https://github.com/skopevoj/spoti.pw/commit/8dc7a7f0ef98d84ee00bd533d7ed1af5c2968ab3))
* the playlist's action row half arranged after opening, its buttons moved by a transform Spotify's layout leaves alone ([9dd784e](https://github.com/skopevoj/spoti.pw/commit/9dd784e11e9f242b503a16724722f200655cdbe8))
* the playlist's colour wash and play disc back over the picture after pressing Play ([8666f7b](https://github.com/skopevoj/spoti.pw/commit/8666f7b4300c6da841930c59783c267b069c540b))
* the playlist's picture stopped short of the title, and Spotify's play disc showed while the page opened ([3007e05](https://github.com/skopevoj/spoti.pw/commit/3007e0564651149508bddf90d446e0caca52b666))
* udpate makefile to support .swift ([82bb7b5](https://github.com/skopevoj/spoti.pw/commit/82bb7b54e4016a80f8915e99cf7e77d189b833c8))


### Performance

* karaoke line views for the lines in sight only, and no blur on the card ([28f2323](https://github.com/skopevoj/spoti.pw/commit/28f23235688d486c424343ca68de6a9f5999b282))
* let the player open and close smoothly with the karaoke card under it ([103cf88](https://github.com/skopevoj/spoti.pw/commit/103cf886f6f354fae0b6d02cc4000c7868a2247b))
* measure the karaoke song off the main thread and make its line views a few a frame ([9bbec02](https://github.com/skopevoj/spoti.pw/commit/9bbec027c3ca6308b7d2f09addafa61e3563d28a))
