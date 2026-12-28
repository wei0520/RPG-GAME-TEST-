extends RefCounted

class Pause:
	const TITLE := "暫　停"
	const RESUME := "繼續遊戲"
	const CONFIRM := "返回主畫面？"
	const WARNING := "本次遊戲進度將會失去。"
	const STAY := "取消"
## 繁體中文。保留 %s、%d 等格式欄位及大括號內的操作名稱。


# 主選單
class Menu:
	const PLAY := "開始試玩"
	const ART_CREDITS := "場景美術"
	const BACK_TO_MENU := "返回"
	const PAUSE := "暫停動態"
	const RESUME := "播放動態"
	const WINDOWED := "視窗模式 [{fullscreen}]"
	const FULLSCREEN := "全螢幕 [{fullscreen}]"


# 創角
class Creation:
	const SWORD_MOVES := "普通攻擊・重擊"
	const BOW_MOVES := "普通射擊・狙擊"
	const STAFF_MOVES := "魔力彈・每發消耗 %s 魔力"
	const NAME := "角色名稱"
	const PLACEHOLDER := "可留空，預設為旅人"
	const BACK_TITLE := "‹　返回主畫面"
	const SUBMIT := "確認名字　›"
	const CHOOSE_WEAPON := "選擇起始武器"
	const PREVIOUS := "上一把武器（{weapon_prev}）"
	const NEXT := "下一把武器（{weapon_next}）"
	const RENAME := "‹　返回取名"
	const CONFIRM_WEAPON := "確認武器　›"


# 房間
class Room:
	const TAKE_KNIFE := "[{interact}] 取走菜刀"
	const MIRROR := "[{interact}] 整理儀容"
	const TALK := "[{interact}] 與%s交談"
	const OPEN_DOOR := "[{interact}] 開門"
	const CLOSE_DOOR := "[{interact}] 關門"
	const LOCKED := "已上鎖"
	const BEDSIDE := "{movement}／方向鍵／點地面下床"
	const LEAVE := "[{interact}] 前往外庭"
	const ENTER := "[{interact}] 回到孤兒院"
	const READ_SIGN := "[{interact}] 查看路牌"
	const SIGN := "西行到農舍。下坡過水井，往西南到鐵匠鋪。"
	const BRIDGE_SIGN := "過橋往林道，沿溪南下到雜貨店。西邊是水井。"
	const FORK := "西南鐵匠鋪，東邊木橋，西北農舍，北坡孤兒院。"
	const EAST_END := "前方的林道暫未開放。"
	const FARM := "農舍・暫未開放"
	const STORE := "雜貨店・暫未開放"
	const SOUTH_END := "村外的道路暫未開放。"
	const SMITHY := "鐵匠鋪・暫未開放"
	const FORGE := "[{interact}] 與班伯特交談"
	const WELL := "水井"
	const EAST := "木欄擋住了去路。"
	const YARD_ERROR := "外庭載入失敗，請再試一次。"


class Mirror:
	const TITLE := "整理儀容"
	const BUILD := "體型"
	const HAIR := "髮型"
	const STYLES := ["自然碎髮", "俐落短髮", "層次狼尾", "鬆柔波浪", "半束編髮", "內彎鮑伯", "高馬尾", "羊毛捲"]
	const CANCEL := "取消"
	const APPLY := "確認"


# 對話
class Dialogue:
	const HISTORY_KEY := "{history} 紀錄"
	const HISTORY_TITLE := "對話紀錄"
	const HISTORY_BACK := "返回  [{history}]"
	const NEXT_LINE := "{interact}／{confirm}／點擊"
	const ACCEPT_GIFT := "{interact}／{confirm}／點擊　收下"
	const CHOOSE := "{choices} 選擇　{interact} 確定"
	const ANSWER := "{interact}／點擊 回答"


# 床邊
class Bed:
	const SLEEP := "現在要睡覺嗎？"
	const TOO_EARLY := "現在睡覺還太早了。"
	const YES := "是"
	const NO := "否"
	const CONTINUE := "{interact}／點擊　繼續"
	const CONFIRM := "{choices} 選擇　　{interact} 確認　　{cancel} 取消"


# 死亡
class Death:
	const DEATH := "您已死亡"
	const RESTART := "重新挑戰"


# 序章
class Opening:
	const SCREAMS := "街道上，只剩尖叫、哭喊和揮之不去的血腥味。"
	const STEPS := "腳步聲越來越近了。"
	const CAUGHT := "抓到你了。"
	const SKIP := "長按{skip_intro}跳過"
