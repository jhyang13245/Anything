extends RefCounted
## 머지 보드 데이터: 아이템 체인, 생산 건물, 할 일(1장).

# 체인별 단계 이름. 같은 체인 같은 단계 두 개를 합치면 다음 단계가 된다.
const CHAINS := {
	"wood": ["나뭇가지", "장작", "판자", "마루판", "서까래"],
	"nail": ["녹슨 못", "못", "망치", "연장통"],
	"water": ["물방울", "바가지 물", "물동이", "가마솥 물"],
	"bean": ["콩알", "콩깍지", "콩 소쿠리", "메주", "된장독"],
}

# 생산 건물: 누르면 재료가 나온다. drops는 [체인, 단계, 확률]
const GENERATORS := {
	"shed": {"name": "헛간", "drops": [["wood", 0, 0.7], ["nail", 0, 0.3]], "max": 14},
	"well": {"name": "우물", "drops": [["water", 0, 1.0]], "max": 14},
	"garden": {"name": "텃밭", "drops": [["bean", 0, 1.0]], "max": 14},
}

const RECHARGE_SECONDS := 4.0

# 처음 보드 배치: [열, 행, 종류, 체인/건물, 단계]
const START_BOARD := [
	[1, 6, "gen", "shed", 0],
	[5, 6, "gen", "well", 0],
	[2, 5, "item", "wood", 0],
	[4, 5, "item", "wood", 0],
	[1, 4, "item", "wood", 0],
	[3, 6, "item", "water", 0],
	[5, 4, "item", "water", 0],
	[3, 4, "item", "nail", 0],
	[0, 5, "item", "nail", 0],
]

# 할 일. needs: [[체인, 단계, 개수], ...]
# game: 재료를 낸 뒤 직접 하는 미니게임("weeds", "jar", "hammer", "pot", "")
# flag: 집 그림에 반영되는 상태, story: 완료 뒤 대사(story_ko.gd의 상수 이름)
const TASKS := [
	{"id": "weeds", "title": "대문 앞 잡초 베기", "needs": [["wood", 1, 1]], "game": "weeds", "flag": "weeds", "story": "T_WEEDS", "xp": 10, "coins": 20},
	{"id": "jars", "title": "장독 닦기", "needs": [["water", 1, 1]], "game": "jar", "flag": "jars", "story": "T_JARS", "xp": 12, "coins": 25},
	{"id": "gate", "title": "대문 바로 세우기", "needs": [["wood", 2, 1], ["nail", 1, 1]], "game": "hammer", "flag": "gate", "story": "T_GATE", "xp": 18, "coins": 30},
	{"id": "maru_dust", "title": "툇마루 물걸레질", "needs": [["water", 2, 1]], "game": "", "flag": "maru_clean", "story": "T_MARU_DUST", "xp": 15, "coins": 30, "unlock": "garden"},
	{"id": "beans", "title": "순자네 콩 갚기", "needs": [["bean", 2, 1]], "game": "", "flag": "beans", "story": "T_BEANS", "xp": 20, "coins": 35},
	{"id": "maru", "title": "툇마루 마루판 갈기", "needs": [["wood", 3, 1], ["nail", 2, 1]], "game": "hammer", "flag": "maru", "story": "T_MARU", "xp": 30, "coins": 50},
	{"id": "pot", "title": "가마솥 닦기", "needs": [["water", 3, 1]], "game": "pot", "flag": "pot", "story": "T_POT", "xp": 30, "coins": 50},
	{"id": "meju", "title": "메주 매달기", "needs": [["bean", 3, 1]], "game": "", "flag": "meju", "story": "T_MEJU", "xp": 40, "coins": 80},
]

const LEVEL_XP := [0, 15, 45, 90, 150, 230, 330]


static func item_name(chain: String, tier: int) -> String:
	return CHAINS[chain][tier]


static func max_tier(chain: String) -> int:
	return CHAINS[chain].size() - 1


static func level_for_xp(xp: int) -> int:
	var lv := 1
	for i in LEVEL_XP.size():
		if xp >= LEVEL_XP[i]:
			lv = i + 1
	return lv
