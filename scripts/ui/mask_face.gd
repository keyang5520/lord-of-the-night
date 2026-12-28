class_name MaskFace
extends RefCounted
## 「가면」 (의심 단계 표시를 한곳에서): 평온 = 태연 · 소문 = 헛기침 · 감시부터 = 송곳니.
## 앞의 소녀는 그대로인데 벽의 그림자 (본모습)가 단계마다 커짐. 그림 assets/pixel/story/mask_*.png (38×38), 큰 초상 표정은 face()

const MASKS: Array[Array] = [["calm", "태연", "smug"], ["cough", "헛기침", "cough"], ["fang", "송곳니", "fang"]]


## 0 태연 · 1 헛기침 · 2 송곳니
static func index(secret: SecretLogic) -> int:
	return mini(secret.stage(), MASKS.size() - 1)


static func label(secret: SecretLogic) -> String:
	return MASKS[index(secret)][1]


## 마을이 보는 이름 (평온 · 소문 · 감시 · 수배 · 발각)
static func stage_name(secret: SecretLogic) -> String:
	return secret.stage_name()


## 둥근 작은 초상 (38×38 도트, 2배 권장 · Nearest)
static func icon(secret: SecretLogic) -> Texture2D:
	return PixelArt.texture("story", "mask_" + String(MASKS[index(secret)][0]))


## 대화창 큰 초상의 표정 id (Portraits)
static func face(secret: SecretLogic) -> String:
	return MASKS[index(secret)][2]


## 밝은 종이 위 글자색
static func color(secret: SecretLogic) -> Color:
	return [CozyTheme.GOOD, CozyTheme.WARN, CozyTheme.BAD][index(secret)]
