extends RefCounted
## 머지 보드 데이터: 아이템 체인, 생산 건물, 덮인 칸, 상자, 기억 조각, 할 일, 주민 부탁, 상점.

# 체인별 단계 이름. 같은 체인 같은 단계 두 개를 합치면 다음 단계가 된다.
const CHAINS := {
	"wood": ["나뭇가지", "장작", "판자", "마루판", "서까래"],
	"nail": ["녹슨 못", "못", "망치", "연장통"],
	"water": ["물방울", "바가지 물", "물동이", "가마솥 물"],
	"bean": ["콩알", "콩깍지", "콩 소쿠리", "메주", "된장독"],
}

# 생산 건물: 누르면 재료가 나온다. drops는 [체인, 단계, 확률]
const GENERATORS := {
	"shed": {"name": "헛간", "drops": [["wood", 0, 0.68], ["nail", 0, 0.32]], "max": 16},
	"well": {"name": "우물", "drops": [["water", 0, 1.0]], "max": 16},
	"garden": {"name": "텃밭", "drops": [["bean", 0, 1.0]], "max": 16},
}

const RECHARGE_SECONDS := 9.0
const CHEST_DROP_CHANCE := 0.035

# 생산 건물 업그레이드: 단계별 비용, 최대 충전 증가, 한 단계 높은 재료가 나올 확률
const GEN_UPGRADES := [
	{"cost": 0, "bonus_max": 0, "tier_up": 0.0},
	{"cost": 60, "bonus_max": 4, "tier_up": 0.15},
	{"cost": 160, "bonus_max": 8, "tier_up": 0.3},
]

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

# 덮인 칸: [열, 행, 단단함(1=잡초, 2=깨진 기와), 숨은 것]
# 숨은 것: "" 없음 / "chest" 상자 / "wood:1" 같은 아이템
# 바로 옆(상하좌우)에서 합칠 때마다 단단함이 1씩 줄고, 0이 되면 걷힌다.
const START_COVERS := [
	[0, 3, 1, "wood:1"], [6, 3, 1, "water:1"],
	[0, 2, 1, ""], [1, 2, 1, "nail:1"], [2, 2, 1, "chest"], [3, 2, 1, ""], [4, 2, 1, "wood:1"], [5, 2, 1, "chest"], [6, 2, 1, ""],
	[0, 1, 2, "water:2"], [1, 1, 2, ""], [2, 1, 2, "wood:2"], [3, 1, 2, "chest"], [4, 1, 2, ""], [5, 1, 2, "nail:2"], [6, 1, 2, ""],
	[0, 0, 2, "chest"], [1, 0, 2, ""], [2, 0, 2, "water:2"], [3, 0, 2, ""], [4, 0, 2, "wood:3"], [5, 0, 2, ""], [6, 0, 2, "chest"],
]

# 할머니의 기억(1장). 상자를 열 때 순서대로 하나씩 나온다.
const MEMORIES := [
	"2001년 여름, 소나기. 할머니 손이 장독 뚜껑보다 빨랐다.",
	"고양이 이름은 일곱 살 지우가 지었다. 누룽지를 좋아해서, 누룽지.",
	"할머니 손등의 흉터. \"장 끓이다 데었다.\"",
	"\"가을에 감 익으면 또 와. 할미가 제일 큰 거 남겨둘게.\" \"약속!\"",
	"버스 뒷유리창. 할머니는 손을 흔들지 않았다. 점점 작아졌다.",
	"장독마다 이름이 있었다. 씨간장, 된장, 하람이 몫, 지우 몫.",
	"할머니는 밥상에 숟가락을 하나 더 놓았다. \"올 사람 몫.\"",
	"읽히지 않는 라벨 하나. '미… 몫'.",
]
const MEMORY_COMPLETE_COINS := 150

# 할 일(이야기). needs: [[체인, 단계, 개수], ...]
# game: 재료를 낸 뒤 직접 하는 미니게임
#   "weeds"/"jar"/"pot" 문지르기, "hammer" 못 박기, "sweep" 빗자루 쓸기, "plank" 마루판 끼우기, "" 없음
# flag: 집 그림에 반영되는 상태, story: 완료 뒤 대사, focus: 완료 연출에서 확대할 곳
const TASKS := [
	{"id": "weeds", "title": "잡초 베기", "needs": [["wood", 1, 1]], "game": "weeds", "flag": "weeds", "story": "T_WEEDS", "xp": 10, "coins": 20, "focus": [360, 400, 1.5]},
	{"id": "jars", "title": "장독 닦기", "needs": [["water", 1, 1]], "game": "jar", "flag": "jars", "story": "T_JARS", "xp": 12, "coins": 25, "focus": [575, 405, 2.4]},
	{"id": "gate", "title": "대문 세우기", "needs": [["wood", 2, 1], ["nail", 1, 1]], "game": "hammer", "flag": "gate", "story": "T_GATE", "xp": 18, "coins": 30, "focus": [105, 395, 2.4]},
	{"id": "maru_dust", "title": "툇마루 쓸기", "needs": [["water", 2, 1]], "game": "sweep", "flag": "maru_clean", "story": "T_MARU_DUST", "xp": 15, "coins": 30, "unlock": "garden", "focus": [360, 300, 1.8]},
	{"id": "beans", "title": "콩 갚기", "needs": [["bean", 2, 1]], "game": "", "flag": "beans", "story": "T_BEANS", "xp": 20, "coins": 35, "focus": []},
	{"id": "maru", "title": "마루판 갈기", "needs": [["wood", 3, 1], ["nail", 2, 1]], "game": "plank", "flag": "maru", "story": "T_MARU", "xp": 30, "coins": 50, "focus": [360, 305, 1.8]},
	{"id": "pot", "title": "가마솥 닦기", "needs": [["water", 3, 1]], "game": "pot", "flag": "pot", "story": "T_POT", "xp": 30, "coins": 50, "focus": [250, 400, 2.4]},
	{"id": "meju", "title": "메주 매달기", "needs": [["bean", 3, 1]], "game": "", "flag": "meju", "story": "T_MEJU", "xp": 40, "coins": 80, "focus": [360, 215, 2.0]},
]

# 주민 부탁: 이야기와 별개로 계속 나온다. 들어주면 엽전과 마음(하트)을 얻는다.
const REQUESTS := [
	{"who": "순자", "text": "장작 좀", "needs": [["wood", 1, 2]], "coins": 18},
	{"who": "순자", "text": "물 한 바가지", "needs": [["water", 1, 1]], "coins": 12},
	{"who": "순자", "text": "콩 좀 줘봐", "needs": [["bean", 1, 2]], "coins": 22, "chain": "bean"},
	{"who": "이장", "text": "회관 문 고칠 못", "needs": [["nail", 1, 2]], "coins": 20},
	{"who": "이장", "text": "판자 한 장만", "needs": [["wood", 2, 1]], "coins": 24},
	{"who": "이장", "text": "회관 물동이", "needs": [["water", 2, 1]], "coins": 26},
	{"who": "하람", "text": "물방울 두 개!", "needs": [["water", 0, 2]], "coins": 10},
	{"who": "하람", "text": "나뭇가지 칼싸움", "needs": [["wood", 0, 2]], "coins": 10},
	{"who": "하람", "text": "콩깍지 까볼래", "needs": [["bean", 1, 1]], "coins": 14, "chain": "bean"},
]

# 마음이 이만큼 쌓이면 선물(상자)과 한마디
const HEART_GIFTS := [3, 6, 10]

# 집 꾸미기: 칸마다 고를 수 있는 것과 값. need는 그 칸이 열리는 할 일 flag
const DECOR := [
	{"slot": "gate_color", "name": "대문 색", "need": "gate", "options": [["기본", 0], ["감빛", 40], ["쪽빛", 40]]},
	{"slot": "flowers", "name": "장독대 꽃", "need": "jars", "options": [["없음", 0], ["봉선화", 60], ["국화", 60]]},
	{"slot": "cushion", "name": "툇마루 방석", "need": "maru", "options": [["없음", 0], ["쪽빛 방석", 50], ["감빛 방석", 50]]},
	{"slot": "chime", "name": "처마 풍경", "need": "", "options": [["없음", 0], ["풍경", 80]]},
]

const LEVEL_XP := [0, 15, 45, 90, 150, 230, 330, 450]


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
