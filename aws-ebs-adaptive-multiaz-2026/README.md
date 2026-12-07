# Amazon EBS Adaptive Volumes (`gp3a` · `io2a`) & Multi-AZ EBS 실무 가이드 (AWS re:Invent 2026)

[한국어](README.md) | [English](README_en.md)

AWS re:Invent 2026에서 발표된 **Amazon EBS Adaptive Volumes(`gp3a`, `io2a`)**와 **Amazon EBS Multi-AZ Volumes(`gp3`, `io2`)**의 과금 구조, 실무 함정, 워크로드별 선택 기준 및 읽기 전용 점검 스크립트입니다.

- **DM 키워드**: `EBSADAPT`
- **확인 기준일**: 2026-12-07 (KST)
- **공식 소스**:
  - [Amazon EBS Adaptive Volumes 공식 페이지](https://aws.amazon.com/ebs/adaptive-volumes/)
  - [Amazon EBS Multi-AZ Volumes 공식 페이지](https://aws.amazon.com/ebs/multi-az/)
  - [AWS What's New: Amazon EBS now supports multi-Availability Zone volumes](https://aws.amazon.com/about-aws/whats-new/2026/11/ebs-multi-az-volumes/)

---

## 1. 일상 비유로 보는 핵심 변화

기존 EBS는 **1TB 창고를 빌려 200GB만 채워도 1TB 월세를 다 내야 했고**, 그 창고 건물(단일 AZ)에 장애가 생기면 앱 레벨에서 따로 복제해 둔 백업이 없는 한 멈췄습니다. AWS가 이번에 내놓은 두 기능은 각각의 고질병을 정조준합니다.

1. **Adaptive Volumes (`gp3a` · `io2a`)**: "프로비저닝 크기 = 최대 성장 상한선", 실제 저장된 바이트(`VolumeConsumedBytes`)만 과금.
2. **Multi-AZ Volumes (`gp3` · `io2`)**: "두 건물 동시 저장", 같은 리전 내 2개 AZ에 동기 복제해 **RPO 0** 보장.

> **주의**: Adaptive Volumes(`gp3a`/`io2a`)와 Multi-AZ Volumes는 **상호 배타(동시 적용 불가)**입니다.

---

## 2. Adaptive Volumes (`gp3a` · `io2a`) 실무 함정 & 손익분기

| 항목 | 기존 `gp3` | 신규 `gp3a` | 신규 `io2a` |
| --- | --- | --- | --- |
| **스토리지 과금** | 프로비저닝 전체 크기 | **실제 저장 데이터 (`VolumeConsumedBytes`)** | **실제 저장 데이터 (`VolumeConsumedBytes`)** |
| **무료 기본 성능** | **3,000 IOPS · 125 MB/s 포함** | **없음 (1,000 IOPS부터 별도 과금)** | 별도 과금 (`io2`와 동일) |
| **500 GB 초과 구간 할인** | 없음 | **자동 인하 (최대 28%↓)** | **자동 인하 (최대 28%↓)** |
| **기대 절감 폭** | 기준 | 250 GB 초과 유휴 볼륨 **최대 50%↓** | `io2` 대비 **최대 25%↓** |
| **Multi-AZ 지원** | 지원 | **미지원** | **미지원** |

### 반드시 챙겨야 할 함정 3가지
1. **소형 볼륨(`< 250 GB`) 요금 역전**: `gp3a`는 무료 3,000 IOPS · 125 MB/s가 빠지므로 OS 부트 볼륨이나 250 GB 미만 볼륨은 기존 `gp3` 유지가 유리합니다.
2. **OS TRIM/discard 미설정 시 과금 미감소**: EBS 쪽 TRIM은 기본 켜져 있지만, 리눅스 OS가 삭제 블록에 `fstrim` 또는 `discard`를 발행하지 않으면 파일을 지워도 `VolumeConsumedBytes`가 줄지 않습니다.
3. **출시 제외 환경**: AWS Outposts, Local Zones, Wavelength 및 일부 리전(UAE·바레인·중국·EU Sovereign Cloud)은 미지원입니다.

---

## 3. Multi-AZ EBS (`gp3` · `io2`) 핵심 스펙 & 제약사항

- **내구성**: `Multi-AZ gp3` **99.9999% (6-nines)** (단일 AZ 99.8~99.9%), `Multi-AZ io2` **99.99999999% (10-nines)** (단일 AZ 99.999%).
- **복구 목표**: **RPO 0** (두 AZ 모두 쓰기 확인 후 앱에 ACK), 단일 API(`FailoverVolumes`) 호출로 **10초 미만**(99% 기준) 스토리지 전환.
- **Standby EC2 불필요**: 스토리지 레이어 자체 복제이므로 대기 AZ에 상시 EC2를 켜둘 필요가 없습니다(빠른 전환을 위한 사전 연결은 선택 가능).
- **도입 전 제약 4가지**:
  1. 볼륨 요금은 단일 AZ의 **정확히 2배**.
  2. 하이퍼바이저 자동 전환이 아닌 **수동 API/콘솔 호출** 기반 → 헬스체크·Failover 런북 구축 필수.
  3. **Auto Scaling Group(ASG), EC2 Spot, EBS Multi-Attach 미지원**.
  4. **Adaptive(`gp3a`/`io2a`)와 동시 사용 불가**.

---

## 4. 즉시 실행 가능한 읽기 전용 점검 스크립트

```bash
chmod +x check_ebs_adaptive_readiness.sh
./check_ebs_adaptive_readiness.sh ap-northeast-2
```

- 리눅스 호스트의 `lsblk --discard` 및 `fstrim.timer` 활성화 여부 확인
- AWS 리전 내 `250 GiB` 이상 `gp3`/`io2` 전환 후보 볼륨 및 `250 GiB` 미만 소형 볼륨 개수 조회
