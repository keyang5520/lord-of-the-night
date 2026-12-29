---
name: today
description: 그날 두 사람이 한 작업을 모아 보여 준다. "오늘 뭐 했지", "어제 작업 보여줘", "작업 내용 정리"처럼 날짜별 작업을 물을 때 사용. 날짜를 주면 그날 것.
---

# 그날 작업 보기

날짜: $ARGUMENTS (비었으면 오늘, 「어제」 같은 말은 날짜로 바꿈)

1. `git fetch -q` (실패하면 이 컴퓨터에 있는 것만 보고, 그렇다고 알림)
2. 그날의 기록 `docs/worklog/YYYY-MM-DD*.md`를 모두 읽음. 아직 받지 않은 원격 기록은 `git ls-tree --name-only origin/main docs/worklog/`로 찾아 `git show origin/main:<파일>`로 읽음
3. 그날의 커밋 `git log --all --no-merges --since="YYYY-MM-DD 00:00" --until="YYYY-MM-DD 23:59:59" --format="%h %an %s"`. 오늘이면 `git status --short`도 봄
4. 사람별로 짧게 보여 줌. 파일은 고치지 않음

```
## YYYY-MM-DD
### 이름
- 한 일: …
- 기획과 달라진 점: … (없으면 「없음」)
- 플레이 확인: …
- 남은 일: …
### 기록에 없는 커밋 · 아직 커밋하지 않은 것
- …
```

기록이 없으면 커밋으로만 정리하고, 기록이 없다고 말한다. 커밋에서 알 수 없는 것을 지어내지 않는다.
