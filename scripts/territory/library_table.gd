class_name LibraryTable
extends Resource
## 영주의 서재 (C-031 ⑧, data/territory/library.tres): 책장 쪽 {id, title, text, source (얻는 곳: start · cellar · review · audit)} · 일기 끝 한 줄 (블랙유머).
## 글은 가안 — writer가 docs/story에서 다듬어 옮길 것 (1막 12쪽 목표)

@export var pages: Array[Dictionary] = []
@export var diary_lines: PackedStringArray = PackedStringArray()
