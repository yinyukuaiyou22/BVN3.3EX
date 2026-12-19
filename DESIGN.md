# BVNY · FLA 游戏界面设计

仅用于本项目的 Flash 舞台、菜单、选人、战斗及相关弹层。美术稿以 **800 × 600 透明画布**交付。所有图例都是提案，未替换游戏资源。对战角色为原创占位头像，名字、分数、页码和按键值仅作排版示范。示例中重复的头像用于检验格子密度。

[打开可操作图册](doc/ui-concepts/index.html) · [主菜单](doc/ui-concepts/03.svg) · [小队选人](doc/ui-concepts/12.svg) · [2v2](doc/ui-concepts/24.svg) · [1v2](doc/ui-concepts/25.svg) · [2v1 镜像](doc/ui-concepts/71.svg)

图册可离线打开。左右键切图，选人页点右页上沿的书签试切分类，点最右箭头翻页。按键、排序和战斗判定展示静态关键帧。

## 实机对照与胜负流程

本次用项目的 AIR 调试器运行已有的 `tools/Test/launch.swf`，观察到启动加载、分栏标题、选人书册、对阵照片、练习 HUD、暂停、单人胜利和失败续关。下图为据此重绘的设计稿。多人胜利依据用户说明、`loading.fla` 与 [WinnerState](BVNscripts/scripts/net/play5d/game/bvn/state/WinnerState.as) 推导。其他模式及条件页按资源和代码设计，未逐一实机验收。

|局内暂停|失败续关|
|---|---|
|[![局内暂停](doc/ui-concepts/37.svg)](doc/ui-concepts/37.svg)|[![失败续关](doc/ui-concepts/52.svg)](doc/ui-concepts/52.svg)|
|保留顶栏、压暗场景、隐藏触控。左侧四项直接叠在战场上，青色双箭头与中文说明随焦点移动。|对白在上，YES 与 NO 分居左右，聚光灯下给倒地角色留位，初始焦点为 YES。|

暂停页第四项画稿显示 BACK TO SELECT，AS 内部键仍是 `BERAK SELECT`。失败页按 [GameOverState](BVNscripts/scripts/net/play5d/game/bvn/state/GameOverState.as) 的 `ct_char` 取实际败者，倒地矢量人仅占位。选择继续后恢复待机，图 53 用重新出战照片示意。选择放弃后进入独立的分数和返回页。

|51 单人胜利|75 双人胜利|76 三人小队胜利|
|---|---|---|
|[![单人](doc/ui-concepts/51.svg)](doc/ui-concepts/51.svg)|[![双人](doc/ui-concepts/75.svg)](doc/ui-concepts/75.svg)|[![三人](doc/ui-concepts/76.svg)](doc/ui-concepts/76.svg)|

主角照片在中央最前层，气泡在照片上方，分数在下方。保留 MORE GAMES 和 EXIT 位置。以本次检查的 P1 选人数组为准，`f0` 显示主角，剩余队友按原顺序进入左侧 `f1` 和右侧 `f2`，缺位隐藏。不要补敌方头像，也不要重复队友填满两侧。图例将 WINNER 和气泡上下错开，避免实机中气泡盖住标题。

## 设置 · 优奈与熊帽菜单

[常规](doc/ui-concepts/39.svg) · [规则](doc/ui-concepts/41.svg) · [镜头](doc/ui-concepts/42.svg) · [手柄](doc/ui-concepts/44.svg) · [屏幕按键](doc/ui-concepts/46.svg) · [保存确认](doc/ui-concepts/50.svg)

![镜头设置中的周年优奈](doc/ui-concepts/42.svg)

**原画是版面锚点。** 以项目顶层 `FlaUi/setting.fla` 为准。沿用三套优奈，不换角色、不镜像、不改变服装配色。图册嵌入缩放后的原画；正式制作仍引用库中原位图。图册中的人物占位说明仅针对对战头像。

|入口|FLA 关联|构图与焦点色|
|---|---|---|
|常规设置|stg_set_ui → 角色图/设置 → 元件 15 复制 → 角色|熊装优奈的金色光效保留，蜂蜜黄焦点与手套金光呼应。控制、手柄、触控与确认弹层示例沿用这张立绘|
|规则设置|rule_ui → 角色2 → 角色图/元件 15 → 规则设置人.png|黑白裙与两只手偶完整露出，樱粉焦点，裙摆后保持暗色|
|镜头设置|Screen → 角色3 → 角色图/角色3图 → 13周年优奈 (2).png|黑裙和小熊依靠背后的熊头花纹衬底分离轮廓，青绿焦点，熊脸避开底边操作提示|

**共用材质与排版**

- 片头约 00:25 和 00:35 的帽兜用深灰平涂、下垂圆耳、短黄眼与白色口鼻。将帽兜开口作为列表区域，外帽 #484651，内侧 #222333。用两层色块画布料阴影，留奶白轮廓和一枚红色领结。
- 片尾约 00:05、00:25 和 01:15 的小熊重复纹样只放在优奈背后。参考插画中的黑白熊搭配和素材中同人画的青色、粉色点缀。漫画表情的斜眼和小嘴用于焦点手偶，网点只出现在焦点条两端。手偶是重新绘制的矢量图形。
- 左侧优奈保留原画比例。右侧熊形从 x=276 延伸至 x=782，文字从 x=376 起，选项值中心在 x=632。正文 19 像素，长标签 16 像素。整体透明，装饰不响应点击。
- 示例每屏最多六行，行距 48。仅选中项由白、黑手偶分别从左右夹住浅色圆条，字色切为深蓝。底部小圆点提示滚动位置。手柄捕获时冻结焦点。滚动列表只动选项，人物和标题静止。末页保留完整「应用」。常规、规则、镜头的应用逻辑与手柄映射的应用／取消分开。
- 图 48、49 是设置面板内的触点示意。进入实机全屏拖放后，优奈和面板应退出按键热区，位置按游戏舞台坐标保存。

|规则设置末页|镜头设置末页|
|---|---|
|[![规则末页](doc/ui-concepts/73.svg)](doc/ui-concepts/73.svg)|[![镜头末页](doc/ui-concepts/74.svg)](doc/ui-concepts/74.svg)|
|拼招、修改灵替按键、镜头最大大小与应用|镜头距离、缩放、震动、画质、实验滤镜与应用|

## 战斗先看谁在消耗资源

![2v2 同场四人独立资源](doc/ui-concepts/24.svg)

同一侧的 **A 在上、B 在下**。看左 B 的例子，头像右边显示 43% 生命，紧贴下方的冰蓝细线是他的耐力。在同一行的耐力下方，数字 0 表示还没有攒满一格气，第一段仍有填充。旁边的「援 就绪」单独对应本队辅助。人物跳到对手身后时，HUD 不换边。

|模式|上沿生命与耐力|角色行内气量|辅助或后备|
|---|---|---|---|
|单人、练习、三人轮替|左右各 A 一行，轮替队友另用小头像|各一行|有辅助才显示|
|同场 2v2|左 A/B、右 A/B，共四条血和四条耐力|两侧各两行，共四份气|每侧至多一个辅助头像|
|同场 1v2|左 A，右 A/B|左一右二|不为左侧补虚位|
|同场 2v1 提案|左 A/B，右 A|左二右一|只镜像槽位，文字与数字保持正向|
|换人 TAG|每侧仅当前出战者占主行，保留共用生命语义|切换后重绑出战者|气条旁标「后备」，无普通援助|
|观战|继承所观战模式|保持该模式行数|不出现玩家操作指令|

### 读数与落点

- 上沿 y=7–69 为 A，双人侧 y=72–134 增加 B。每人一行，头像、字母、短名、生命百分比在同一组里。薄荷色粗条为生命，冰蓝细线为耐力，下方三段是气量，数字为已满格数。时间居中，左右文字不翻转。
- 辅助头像及就绪条在各自队伍最后一行下方。单人 y=73，双人 y=138。底角让给实机触控，左侧方向键、右侧动作键、底部 PAUSE。图 28 的按键仅示意占位，按实际自定义坐标布置。
- 战斗主体 y=170–540 保持透明。只有开局、连击、临时判定、暂停等可短时进入。耐力过载显示「耗尽」，阵亡显示 K.O. 并保留本回合位置，剩余角色不跳行。无辅助时收掉头像与进度，不能误报就绪。
- 主色为墨蓝 `#202134`、生命薄荷绿 `#87E4CF`、耐力冰蓝 `#83CAF0`。气量用左紫 `#BFB0F6` 与右橙 `#FF9981`，字母与行序提供第二种辨识。同角色三项数据靠紧，避免跨屏找读数。

### 当前实现与补齐条件

[GameMode.as](BVNscripts/scripts/net/play5d/game/bvn/data/GameMode.as) 中 10–13 每边选三人，14/15 同场双人，16/17 换人。20–23 单人，24/25 的 P1 选一人、P2 选两人。40 为练习。**左二右一没有独立模式号**，图 71 是布局兼容稿。30 有常量，当前主菜单没有生存入口。

|数据|源码已经绑定|落地还需要什么|
|---|---|---|
|血|[FightBar](BVNscripts/scripts/net/play5d/game/bvn/ui/fight/FightBar.as) 中 bar1/2 为双方主角，bar3 左副、bar4 右副。1v2 仅启用 bar4|2v1 需要把左副的启用条件与实际人数对齐。不要通过翻转整张 HUD 换边|
|耐力|energy1/2 目前只绑定两侧主角。[EnergyBar](BVNscripts/scripts/net/play5d/game/bvn/ui/fight/EnergyBar.as) 读 energy / energyMax 与 energyOverLoad|双人侧补一条副耐力，读该侧 fighter2。绘制、复位、卸载都随角色绑定|
|气|[FightUI](BVNscripts/scripts/net/play5d/game/bvn/ui/fight/FightUI.as) 的两条 QiBar 绑定 currentFighter。[QiBar](BVNscripts/scripts/net/play5d/game/bvn/ui/fight/QiBar.as) 按 qi / 100 显示，最多三格|每个同场 B 补独立气条。复用纯气量绘制，避免复制带援助的整套 QiBar|
|辅助|[GameRunFighterGroup](BVNscripts/scripts/net/play5d/game/bvn/data/GameRunFighterGroup.as) 每组一个 fuzhu，头像取它，现有就绪进度取所绑定角色的 fzqi / 100|沿用 currentFighter 的显示口径。一个头像不表示两名角色共用 fzqi。若未来允许分别发起援助，须先确认调用者与扣费规则|
|时间轴|startKOmc、nummc、timemc、bar1..4 和既有事件是接线契约|维持实例身份和镜像锚点。按 start、start_final、ko、timeover、drawgame、winner 核对，保留 fight 与 complete 回调，退场后清空覆盖层|

参考 [《2XKO》实机界面](https://games.gg/2xko/guides/2xko-champion-guide-braum/) 的上方生命与下方能量分区，以及 [Riot 的双人机制说明](https://2xko.riotgames.com/en-us/news/game-updates/new-duo-features-coming-to-2xko-next-week/) 中双方分别消费能量的情况。漫威方向对照了 [《MARVEL Tōkon》官方介绍](https://blog.playstation.com/2025/08/11/marvel-tokon-fighting-souls-30-minutes-with-the-4v4-tag-fighter/) 和 [《终极漫威 vs. 卡普空 3》画面手册](https://static.capcom.com/manuals/umvc3/UMVC3_360_DMNL_EN.pdf#page=4)。前者全队共用生命，适合研究队伍信息如何集中，本项目同场角色仍各自显示生命。以上只借鉴信息位置与辨识方式。

## 选人 · 旅行相册

![选人及分类侧签](doc/ui-concepts/12.svg)

参考 `FlaUi/新翻页.fla` 的上下翻页方式，保留左边上下双方、右边角色格、最右边翻页。图中左侧用大头像、VS 与编号区分已锁定阵容。示例右侧的五列七行来自本次检查的布局样本，60 × 60 为逻辑格。画稿在相册上沿预留书签空间，坐标需按运行布局重新换算。

|区域|提案位置或条件|交互|
|---|---|---|
|玩家展示|左页 x=42–379，上 P1 下 P2|只展示当前模式允许的人数，确认留下编号，取消倒退一位|
|右页分类签|x=399 起，间隔 62，选中签上移 13 像素|全部、死神、火影、其他、收藏为暂拟名称。激活签外伸并加三角，焦点与已选分类分开|
|头像页|x=399–707，y=70–500|独立双游标。子框打开时锁定外层，返回先收子框|
|上下翻页|最右 x=731–785，原元件 up/down 的注册点约在 x=752|只翻当前分类页。分类签与导航固定，不能跟随 bg.y 一起滑走|
|援助与选图|流程切换时隐藏人物签|16/17 直接跳过援助。16 双方自排，17 右方自动排|

**后续分类提案，尚未接入 AS。** 用稳定的角色 ID 建立分类映射，显示名和文件名不参与判断。全部保留原始顺序和子框归属。切签后回到分类第一页，保留已锁定队员，让未锁定游标落到可用格。空分类禁用确认及翻页，仍可切回全部。双人共看一个头像页，分类变更不得取消另一方已锁定的角色。手柄进入上方书签行后左右选签、确认切换、向下回格子。触摸用独立热区，禁用装饰层鼠标响应。收藏只演示空状态，未规定存档格式。

新翻页的 FLA 帧脚本样本把 8 页和 600 步长写死。[SelectFighterStage](BVNscripts/scripts/net/play5d/game/bvn/state/SelectFighterStage.as) 则根据 layout、行偏移和最大行号计算页高与页数，存在至少八页的路径。分类落地时需要统一两边的分页来源，分类内一页应禁用箭头，避免翻出七页空白。图册的全部分类循环八页仅供试用。

## 标题与菜单 · 旅行剪影

![主菜单](doc/ui-concepts/03.svg)

实机标题菜单以橙金字从左向右展开，父选项和子选项同时可见。03–08 保留六项主菜单与分栏，爪印标记当前路径，空余列展示贴角照片。09 设置入口沿用之前的熊形菜单。用户提供的 MENU 视频是熊形、爪印及局部色彩的参考。

设置页把标题菜单的大熊轮廓改成优奈的帽兜，左侧立绘与帽兜边缘轻微叠放。选人用摊开的相册，战斗用镜像读条，结算用胜者立绘与大字，旅行物件仅作衔接。不要黄纸、写实皮革、旧化贴图、铺满屏幕的按钮卡片或通用应用导航栏。

## 原版与项目对照

以 `FlaUi/剑分享的源文件/ui/` 下同名 FLA 为原版，以 `FlaUi/` 顶层同名文件作改版对照，另查新翻页和对战翻新。面板备份、RECOVER 和带数值名称的修改副本不代替原版。下表依据内部 XML、导出类与帧标签，不能据此判定哪个 SWF 已发布。缺顶层同名文件也不等于缺运行资源。

|FLA|原版证据|当前差异与设计覆盖|
|---|---|---|
|title|stg_title、stg_test，menu 帧的 btnct|顶层保留 stg_title。按 [getGameMenu](BVNscripts/scripts/net/play5d/game/bvn/mob/GameInterfaceManager.as) 展示六入口和子菜单，03–09|
|common_ui|logo_movie、trans_mc、select_arrow_mc、mc_congratulations、mc_win_all|关键导出沿用。转场保留原拼写 fadin / stop / fadout，01、10、56–57|
|select|stg_select 下有 bg，另有选角、双方展示及选图导出|顶层和新翻页有 up、down。11–18、69–70 覆盖人数、形态、分类和空态|
|loading|loading_cover_mc、loading_fight_mc、loading_select_ui_mc、winner_stg_mc 等|改版仍见排序与胜者元件。02、19–21、51。LoadingState 从 fight 域创建 loading_fight_mc，发布前须核实实际资源域|
|fight|ui_fight 下的 hpbarmc、fzqi1/2、hits1/2、startKOmc|同名实例保留。新需求主要是副角色资源绑定。22–38、71–72|
|setting|stg_set_ui、keyset_mc、key_set_dialog_mc|改版增加 rule_ui 和 Screen。39–50、73–74，常规、规则、镜头分开，手柄与触摸保留各自入口|
|gameover|stg_gameover_mc，continue、continue_yes、continue_no、gameover|顶层仍见四标签和 btn_yes、btn_no、btn_back。52–55|
|howtoplay|movie_howtoplay 与 skip_btn|顶层保留 skip、destory 原拼写。58|
|bigmap|big_map_mc、point_mc、cloud_mc|顶层无同名稿。62 作路线图保留|
|mosou|ui_mosou 与敌方血条系列|顶层无同名稿。63 作条件稿，不增加无双入口|
|dialog_ui|dialog_mosou_status、dialog_select_fighter、dialog_confrim|顶层无同名稿。60–61、64–65 记录弹窗关系，另补暂停、保存和联网条件页|

### 实现验收

1. 以 [运行注意事项](doc/runtime-pitfalls.md) 核对透明装饰、热区、滚动和位图缓存。先测 PC，再按需要验证触屏。设置末项 APPLY 必须能滚到，按键捕获时避免事件穿透。
2. 让双方 A/B 各消耗不同的气与耐力，再分别受伤。确认四行对应、辅助不重复、镜像数字正向。检查一人阵亡、复位、换人、返回选人后重新组队。
3. 用长角色名、最后一页、空分类以及双游标重叠试版。检查载入前后的页高与总页数。所有元件名与帧标签保持原拼写，文案变更不改逻辑键。

## 逐页图例

下列缩图可点开查看原尺寸。首页与末页是同一设置列表的两个滚动位置，判定图是时间轴关键帧，条件页不代表当前菜单已经开放。

### 启程与菜单

|界面|界面|
|---|---|
|**01　启动标识**<br>[![启动标识](doc/ui-concepts/01.svg)](doc/ui-concepts/01.svg)<br>logo_movie 播放期间只留项目标识。|**02　公共加载**<br>[![公共加载](doc/ui-concepts/02.svg)](doc/ui-concepts/02.svg)<br>进度条按真实加载量填充，未取得总量时隐藏百分比。|
|**03　标题与主菜单**<br>[![标题与主菜单](doc/ui-concepts/03.svg)](doc/ui-concepts/03.svg)<br>btnct 挂接六项，练习和制作组直接可见。|**04　小队模式**<br>[![小队模式](doc/ui-concepts/04.svg)](doc/ui-concepts/04.svg)<br>保留 TEAM 层级，返回时焦点回到父项。|
|**05　小队对战**<br>[![小队对战](doc/ui-concepts/05.svg)](doc/ui-concepts/05.svg)<br>保留 3 ON 3 层级，返回时焦点回到父项。|**06　同屏对战**<br>[![同屏对战](doc/ui-concepts/06.svg)](doc/ui-concepts/06.svg)<br>保留 2 ON 2 层级，返回时焦点回到父项。|
|**07　换人**<br>[![换人](doc/ui-concepts/07.svg)](doc/ui-concepts/07.svg)<br>保留 TAG 层级，返回时焦点回到父项。|**08　单人模式**<br>[![单人模式](doc/ui-concepts/08.svg)](doc/ui-concepts/08.svg)<br>保留 SINGLE 层级，返回时焦点回到父项。|
|**09　设置入口**<br>[![设置入口](doc/ui-concepts/09.svg)](doc/ui-concepts/09.svg)<br>保留 OPTIONS 层级，返回时焦点回到父项。|**10　公共转场**<br>[![公共转场](doc/ui-concepts/10.svg)](doc/ui-concepts/10.svg)<br>trans_mc 的 stop 为切换点，退场后移除装饰。|


### 选人与出发

|界面|界面|
|---|---|
|**11　单人选人**<br>[![单人选人](doc/ui-concepts/11.svg)](doc/ui-concepts/11.svg)<br>单人、练习均使用一人槽。|**12　小队选人**<br>[![小队选人](doc/ui-concepts/12.svg)](doc/ui-concepts/12.svg)<br>三人依次确认，保留出场编号。|
|**13　2v2选人**<br>[![2v2选人](doc/ui-concepts/13.svg)](doc/ui-concepts/13.svg)<br>双方各两人，同场作战。|**14　1v2选人**<br>[![1v2选人](doc/ui-concepts/14.svg)](doc/ui-concepts/14.svg)<br>左边一人，右边两人，禁止镜像补位。|
|**15　换人选人**<br>[![换人选人](doc/ui-concepts/15.svg)](doc/ui-concepts/15.svg)<br>两枚编号分别对应首发和后备，选完跳过援助。|**16　人物子框**<br>[![人物子框](doc/ui-concepts/16.svg)](doc/ui-concepts/16.svg)<br>形态框覆盖局部格子，取消只关闭子框。|
|**17　援助选择**<br>[![援助选择](doc/ui-concepts/17.svg)](doc/ui-concepts/17.svg)<br>每方一个辅助位，仅在流程进入 initAssist 时出现。|**18　选地图**<br>[![选地图](doc/ui-concepts/18.svg)](doc/ui-concepts/18.svg)<br>地图名绑定配置，缩略图与高亮同步，示例为折页占位。|
|**19　小队排序**<br>[![小队排序](doc/ui-concepts/19.svg)](doc/ui-concepts/19.svg)<br>三张编号照片，按 SelectIndexUI 分配操作权。|**20　换人排序**<br>[![换人排序](doc/ui-concepts/20.svg)](doc/ui-concepts/20.svg)<br>16 双方自排，17 右侧自动随机，自动侧不接收点击。图示为 16。|
|**21　对战加载**<br>[![对战加载](doc/ui-concepts/21.svg)](doc/ui-concepts/21.svg)<br>loading_fight_mc.sltui 放阵容，完成前禁止提前进场。||


### 战斗与判定

|界面|界面|
|---|---|
|**22　单人 HUD**<br>[![单人 HUD](doc/ui-concepts/22.svg)](doc/ui-concepts/22.svg)<br>主血条、计时、气量与援助状态。|**23　小队 HUD**<br>[![小队 HUD](doc/ui-concepts/23.svg)](doc/ui-concepts/23.svg)<br>队友缩略照表示余下阵容。|
|**24　2v2 HUD**<br>[![2v2 HUD](doc/ui-concepts/24.svg)](doc/ui-concepts/24.svg)<br>两边各有两排血、耐力和气。辅助头像与就绪条每队一组。|**25　1v2 HUD**<br>[![1v2 HUD](doc/ui-concepts/25.svg)](doc/ui-concepts/25.svg)<br>仅右侧增加 B 的血、耐力和气。|
|**26　换人 HUD**<br>[![换人 HUD](doc/ui-concepts/26.svg)](doc/ui-concepts/26.svg)<br>后备在底部以头像提示，不绘制同屏副条或援助头像。|**27　观战 HUD**<br>[![观战 HUD](doc/ui-concepts/27.svg)](doc/ui-concepts/27.svg)<br>沿用实际模式人数，加观战标识，隐藏玩家操作提示。|
|**28　练习 HUD**<br>[![练习 HUD](doc/ui-concepts/28.svg)](doc/ui-concepts/28.svg)<br>连击数独立，图例采用无限时间。|**29　开局**<br>[![开局](doc/ui-concepts/29.svg)](doc/ui-concepts/29.svg)<br>中央为短暂播报，结束后清空，不能遮住计时器。|
|**30　决胜局**<br>[![决胜局](doc/ui-concepts/30.svg)](doc/ui-concepts/30.svg)<br>中央为短暂播报，结束后清空，不能遮住计时器。|**31　开打**<br>[![开打](doc/ui-concepts/31.svg)](doc/ui-concepts/31.svg)<br>中央为短暂播报，结束后清空，不能遮住计时器。|
|**32　击倒**<br>[![击倒](doc/ui-concepts/32.svg)](doc/ui-concepts/32.svg)<br>中央为短暂播报，结束后清空，不能遮住计时器。|**33　时间到**<br>[![时间到](doc/ui-concepts/33.svg)](doc/ui-concepts/33.svg)<br>中央为短暂播报，结束后清空，不能遮住计时器。|
|**34　平局**<br>[![平局](doc/ui-concepts/34.svg)](doc/ui-concepts/34.svg)<br>中央为短暂播报，结束后清空，不能遮住计时器。|**35　回合胜者**<br>[![回合胜者](doc/ui-concepts/35.svg)](doc/ui-concepts/35.svg)<br>winner 帧在战场内播报，与结算台词页分离。|
|**36　闯关计分**<br>[![闯关计分](doc/ui-concepts/36.svg)](doc/ui-concepts/36.svg)<br>分数与已胜回合靠近顶栏。|**37　暂停**<br>[![暂停](doc/ui-concepts/37.svg)](doc/ui-concepts/37.svg)<br>按当前四项排列。角色复位需二次确认。|
|**38　复位确认**<br>[![复位确认](doc/ui-concepts/38.svg)](doc/ui-concepts/38.svg)<br>仅说明复位影响，取消保留当前对局。||


### 设置与输入

|界面|界面|
|---|---|
|**39　常规设置**<br>[![常规设置](doc/ui-concepts/39.svg)](doc/ui-concepts/39.svg)<br>保留玩家区分与独立手柄入口。|**40　常规设置末页**<br>[![常规设置末页](doc/ui-concepts/40.svg)](doc/ui-concepts/40.svg)<br>示意滚动到列表末尾，保存项始终可达。|
|**41　规则设置**<br>[![规则设置](doc/ui-concepts/41.svg)](doc/ui-concepts/41.svg)<br>继续下滚可见拼招、灵替按键等规则。|**42　镜头设置**<br>[![镜头设置](doc/ui-concepts/42.svg)](doc/ui-concepts/42.svg)<br>预设与单项分行，实验功能保留标识。|
|**43　控制设置**<br>[![控制设置](doc/ui-concepts/43.svg)](doc/ui-concepts/43.svg)<br>键盘输入是开关，屏幕按键进入下一页。|**44　手柄映射**<br>[![手柄映射](doc/ui-concepts/44.svg)](doc/ui-concepts/44.svg)<br>P2 复用同一结构，更换页眉与设备。|
|**45　手柄映射末页**<br>[![手柄映射末页](doc/ui-concepts/45.svg)](doc/ui-concepts/45.svg)<br>按键仅示例，应用和取消分开。|**46　屏幕按键**<br>[![屏幕按键](doc/ui-concepts/46.svg)](doc/ui-concepts/46.svg)<br>长标签与值分列，自定义进入拖放页。|
|**47　按键捕获**<br>[![按键捕获](doc/ui-concepts/47.svg)](doc/ui-concepts/47.svg)<br>显示正在绑定的动作，等待输入时冻结列表焦点。|**48　自定义触控**<br>[![自定义触控](doc/ui-concepts/48.svg)](doc/ui-concepts/48.svg)<br>仅示意触点，保留中部视野，拖动后可确认。|
|**49　单键调整**<br>[![单键调整](doc/ui-concepts/49.svg)](doc/ui-concepts/49.svg)<br>CustomSetBtnItemUI 调节当前选中按键的缩放。|**50　保存确认**<br>[![保存确认](doc/ui-concepts/50.svg)](doc/ui-concepts/50.svg)<br>取消返回编辑状态，不丢失焦点。|


### 结算与辅助

|界面|界面|
|---|---|
|**51　单人胜利**<br>[![获胜页](doc/ui-concepts/51.svg)](doc/ui-concepts/51.svg)<br>winner_stg_mc 显示胜者和可换行台词，分数按模式显示。|**52　是否续关**<br>[![是否续关](doc/ui-concepts/52.svg)](doc/ui-concepts/52.svg)<br>优先展示可选的两项和失败方，沿用 continue 分支。|
|**53　续关通过**<br>[![续关通过](doc/ui-concepts/53.svg)](doc/ui-concepts/53.svg)<br>continue_yes 只作已确认反馈。|**54　放弃续关**<br>[![放弃续关](doc/ui-concepts/54.svg)](doc/ui-concepts/54.svg)<br>continue_no 过渡后进入结束页。|
|**55　游戏结束**<br>[![游戏结束](doc/ui-concepts/55.svg)](doc/ui-concepts/55.svg)<br>gameover 帧保留分数、角色和返回入口。|**56　通关祝贺**<br>[![通关祝贺](doc/ui-concepts/56.svg)](doc/ui-concepts/56.svg)<br>mc_congratulations 用章面短暂播报。|
|**57　最终成绩**<br>[![最终成绩](doc/ui-concepts/57.svg)](doc/ui-concepts/57.svg)<br>mc_win_all 的最终分值单列，长数字不截断。|**58　玩法演示**<br>[![玩法演示](doc/ui-concepts/58.svg)](doc/ui-concepts/58.svg)<br>movie_howtoplay 保留跳过按钮，操作按动作名示意。|
|**59　制作组**<br>[![制作组](doc/ui-concepts/59.svg)](doc/ui-concepts/59.svg)<br>名单取 CreditsState 实际内容，示例仅排栏目。|**60　通用提示**<br>[![通用提示](doc/ui-concepts/60.svg)](doc/ui-concepts/60.svg)<br>单出口提示框，正文按实际消息替换。|
|**61　退出确认**<br>[![退出确认](doc/ui-concepts/61.svg)](doc/ui-concepts/61.svg)<br>示例采用取消优先，确认后才退出。||


### 原版保留与条件页

|界面|界面|
|---|---|
|**62　大地图**<br>[![大地图](doc/ui-concepts/62.svg)](doc/ui-concepts/62.svg)<br>big_map_mc 与 point_mc 表示路线和当前节点，不代替对战选图。|**63　无双战斗**<br>[![无双战斗](doc/ui-concepts/63.svg)](doc/ui-concepts/63.svg)<br>ui_mosou 的敌方信息单列，不挪用双人规则。|
|**64　无双状态**<br>[![无双状态](doc/ui-concepts/64.svg)](doc/ui-concepts/64.svg)<br>dialog_mosou_status 与 coin_mc 单独承载状态，数值为占位。|**65　原版选角对话框**<br>[![原版选角对话框](doc/ui-concepts/65.svg)](doc/ui-concepts/65.svg)<br>dialog_select_fighter 保留头像、返回与确认。|
|**66　出招表**<br>[![出招表](doc/ui-concepts/66.svg)](doc/ui-concepts/66.svg)<br>MoveListSp 条件页，当前暂停列表不新增入口，招式示例不作攻略。|**67　创建房间**<br>[![创建房间](doc/ui-concepts/67.svg)](doc/ui-concepts/67.svg)<br>LANHostCreateDialog 仅作条件稿，不在标题新增联网按钮。|
|**68　离开房间**<br>[![离开房间](doc/ui-concepts/68.svg)](doc/ui-concepts/68.svg)<br>LANExitDialog 与退出游戏使用不同文案。||


### 分类功能预留

|界面|界面|
|---|---|
|**69　分类选中**<br>[![分类选中](doc/ui-concepts/69.svg)](doc/ui-concepts/69.svg)<br>火影签外伸并带实心三角。示例为切换后第一页，头像仅示意。|**70　分类空态**<br>[![分类空态](doc/ui-concepts/70.svg)](doc/ui-concepts/70.svg)<br>收藏为空时保留双方已锁定阵容，禁用翻页，允许切回全部。|


### 多人战斗补充

|界面|界面|
|---|---|
|**71　2v1 镜像**<br>[![2v1 镜像](doc/ui-concepts/71.svg)](doc/ui-concepts/71.svg)<br>设计预留。仅左侧增加 B 的血、耐、气，右侧单人保持 A。|**72　阵亡与耐力耗尽**<br>[![阵亡与耐力耗尽](doc/ui-concepts/72.svg)](doc/ui-concepts/72.svg)<br>左 B 失去战斗能力，保留空槽。右 A 耐力耗尽，用文字与空轨双重提示。|
