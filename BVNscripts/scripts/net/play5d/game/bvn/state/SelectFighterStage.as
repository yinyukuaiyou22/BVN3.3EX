package net.play5d.game.bvn.state
{
   import com.greensock.*;
   import com.greensock.easing.*;
   import flash.display.DisplayObject;
   import flash.events.*;
   import flash.geom.Point;
   import flash.text.TextField;
   import flash.text.TextFormat;
   import flash.system.Capabilities;
   import flash.utils.*;
   import net.play5d.game.bvn.*;
   import net.play5d.game.bvn.ctrl.*;
   import net.play5d.game.bvn.data.*;
   import net.play5d.game.bvn.events.*;
   import net.play5d.game.bvn.input.*;
   import net.play5d.game.bvn.ui.*;
   import net.play5d.game.bvn.ui.select.*;
   import net.play5d.game.bvn.utils.*;
   import net.play5d.kyo.stage.*;
   import net.play5d.kyo.utils.*;
import net.play5d.game.bvn.Debugger;
import net.play5d.game.bvn.mob.views.ViewManager;
   
   public class SelectFighterStage implements Istage
   {
      
      public static var AUTO_FINISH:Boolean = true;

      public static var SELECT_STATE:int = 0;
      public static var PAGE_HEIGHT:Number = 600;
      public static var TOTAL_PAGES:int = 1;
      public static var CURRENT_PAGE:int = 0;

      private static const SELECT_STATE_FIGHTER:int = 0;
      
      private static const SELECT_STATE_ASSIST:int = 1;
      
      private static const SELECT_STATE_MAP:int = 2;
      
      public var _selectState:int;
      
      private var _ui:*;
      
      private var _config:SelectStageConfigVO;
      
      private var _curListConfig:SelectCharListConfigVO;
      
      private var _itemObj:Object;
      
      private var _p1Slt:SelecterItemUI;
      
      private var _p2Slt:SelecterItemUI;
      
      private var _p1SelectedGroup:SelectedFighterGroup;
      
      private var _p2SelectedGroup:SelectedFighterGroup;
      
      private var _mapSelectUI:MapSelectUI;
      
      private var _curStep:int = 0;
      
      private var _tweenTime:int = 500;
      
      private var _twoPlayerSelectFin:Boolean;

      // 批次6.8（方案B）：人物子框 — 当前展开子框的角色 + 手柄在子框网格中的焦点
      public var p1ShowingPlugin:SelectFighterItem;
      public var p2ShowingPlugin:SelectFighterItem;
      public var p1PlugPoint:Point;
      public var p2PlugPoint:Point;

      private var tabs:BookTabs;
      private var search:BookSearch;
      private var searchChild:SelectFighterItem;
      private var searchPlayer:SelecterItemUI;
      private var pageLabel:TextField;
      private static const STEP_X:int = 68;
      private static const STEP_Y:int = 95;

      public function SelectFighterStage()
      {
         super();
         this.p1PlugPoint = new Point(0,0);
         this.p2PlugPoint = new Point(0,0);
      }
      
      public function get display() : DisplayObject
      {
         return this._ui;
      }

      public function build() : void
      {
         this._config = GameData.I.config.select_config;
         this._ui = ResUtils.I.createDisplayObject(ResUtils.I.select,ResUtils.SELECT);
         GameRender.add(this.render);
         GameInputer.focus();
         GameInputer.enabled = false;
         this.initPagination();
         this.nextStep();
         SoundCtrl.I.BGM(AssetManager.I.getSound("select"));
         StateCtrl.I.clearTrans();
         KeyBoarder.focus();
         // 批次 6.12 修复：移除 MainGame.I.stage.dispatchEvent(DataEvent)（#1006 风险源）
         // 改为 GameEvent 单例派发（更安全，无 stage 依赖）
         try { GameEvent.dispatchEvent("SELECT_FIGHTER", null, false, false); } catch(_e:Error) {}
         // 批次 6.12 修复：refreshMultiPadCache 内部已用 var pads:* 修 #1006（批次 6.9）
         try { ViewManager.I.refreshMultiPadCache(); } catch(_e:Error) {}
      }
      
      private function initFighter() : void
      {
         Debugger.log("初始化选人");
         this.clear();
         this._selectState = 0;
         SELECT_STATE = 0;
         this.buildList(this._config.charList);
         tabs = new BookTabs(_ui,FighterModel.I.bookCategories(_config.charList),filterBook);
         _ui.addChild(tabs);
         GameData.I.p1Select = new SelectVO();
         if(Boolean(GameMode.isVsPeople()) || Boolean(GameMode.isVsCPU()))
         {
            GameData.I.p2Select = new SelectVO();
         }
         GameInputer.enabled = false;
         setTimeout(this.initSelecter,this._tweenTime);
      }
      
      private function initAssist() : void
      {
         Debugger.log("初始化辅助");
         this.clear();
         this._selectState = SELECT_STATE = 1;
         this.buildList(this._config.assistList);
         GameInputer.enabled = false;
         setTimeout(this.initSelecter,this._tweenTime);
      }
      
      private function fadOutList(param1:Function = null) : void
      {
         var _loc5_:* = undefined;
         var _loc2_:Number = NaN;
         GameInputer.enabled = false;
         var _loc3_:Number = GameConfig.GAME_SIZE.x / 2 - 30;
         var _loc4_:Number = GameConfig.GAME_SIZE.y / 2 - 30;
         for each(_loc5_ in this._itemObj)
         {
            _loc2_ = Math.random() * 0.1;
            TweenLite.to(_loc5_.ui,0.2,{
               "x":_loc3_,
               "y":_loc4_,
               "scaleX":0,
               "scaleY":0,
               "delay":_loc2_
            });
         }
         if(param1 != null)
         {
            TweenLite.delayedCall(0.3,param1);
         }
      }
      
      private function clear() : void
      {
         if(search)
         {
            search.close();
            if(search.parent) search.parent.removeChild(search);
            search = null;
         }
         if(tabs && tabs.parent) tabs.parent.removeChild(tabs);
         tabs = null;
         clearCells();
         clearPlayers();
      }

      private function filterBook(roster:SelectCharListConfigVO):Boolean
      {
         if(!GameInputer.enabled || !activePlayer() || GameUI.showingDialog() ||
            (search && search.opened) || _ui.bg.y != -CURRENT_PAGE * PAGE_HEIGHT) return false;
         clearCells();
         buildList(roster);
         focusPage(_p1Slt,0,0);
         focusPage(_p2Slt,0,4);
         return true;
      }

      private function clearCells():void
      {
         searchChild = null;
         searchPlayer = null;
         var _loc1_:* = undefined;
         // 批次6.8（方案B）：收起并清空当前展开的人物子框
         if(this.p1ShowingPlugin)
         {
            try { this.p1ShowingPlugin.closePlugins(); } catch(e:Error) {}
            this.p1ShowingPlugin = null;
         }
         if(this.p2ShowingPlugin)
         {
            try { this.p2ShowingPlugin.closePlugins(); } catch(e:Error) {}
            this.p2ShowingPlugin = null;
         }
         this.p1PlugPoint = new Point(0,0);
         this.p2PlugPoint = new Point(0,0);
         if(Boolean(this._itemObj))
         {
            for each(_loc1_ in this._itemObj)
            {
               _loc1_.removeEventListener("mouseOver",this.selectFighterMouseHandler);
               _loc1_.removeEventListener("click",this.selectFighterMouseHandler);
               _loc1_.removeEventListener("touchTap",this.selectFighterTouchHandler);
               TweenLite.killTweensOf(_loc1_.ui);
               _loc1_.destory();
            }
            this._itemObj = null;
         }
      }

      private function clearPlayers():void
      {
         if(Boolean(this._p1Slt))
         {
            this._p1Slt.destory();
            this._p1Slt = null;
         }
         if(Boolean(this._p2Slt))
         {
            this._p2Slt.destory();
            this._p2Slt = null;
         }
         if(Boolean(this._mapSelectUI))
         {
            this._mapSelectUI.destory();
            this._mapSelectUI = null;
         }
         if(Boolean(this._p1SelectedGroup))
         {
            this._p1SelectedGroup.destory();
            this._p1SelectedGroup = null;
         }
         if(Boolean(this._p2SelectedGroup))
         {
            this._p2SelectedGroup.destory();
            this._p2SelectedGroup = null;
         }
      }
      
      private function buildList(param1:SelectCharListConfigVO) : void
      {
         var _loc2_:int = 0;
         var _loc3_:SelectCharListItemVO = null;
         var _loc4_:SelectFighterItem = null;
         var _loc5_:Number = NaN;
         var _loc6_:Number = NaN;
         var _loc7_:Number = NaN;
         this._curListConfig = param1.bookLayout();
         var _loc12_:Array = this._curListConfig.list;
         this._itemObj = {};
         var _loc13_:Number = GameConfig.GAME_SIZE.x / 2 - 30;
         var _loc14_:Number = GameConfig.GAME_SIZE.y / 2 - 30;
         PAGE_HEIGHT = GameConfig.GAME_SIZE.y;
         TOTAL_PAGES = Math.max(1,Math.ceil(this._curListConfig.VCount / 4));
         CURRENT_PAGE = 0;
         this._ui.bg.y = 0;
         pageLabel.visible = true;
         updatePageControls();
         Debugger.log("[SelectFighterStage] book pages:",TOTAL_PAGES,"items:",_loc12_.length);

         while(_loc2_ < _loc12_.length)
         {
            _loc3_ = _loc12_[_loc2_];
            _loc4_ = this.addFighterItem(_loc3_);
            if(Boolean(_loc4_))
            {
               // 逻辑坐标按画面连续编号，只有绘制时给书脊留出额外间距。
               _loc5_ = (_loc3_.x < 4 ? 122 : 424) + (_loc3_.x % 4) * STEP_X;
               _loc6_ = 134 + (_loc3_.y % 4) * STEP_Y + int(_loc3_.y / 4) * PAGE_HEIGHT;
               _loc4_.ui.scaleX = 0;
               _loc4_.ui.scaleY = 0;
               _loc4_.ui.x = _loc13_;
               _loc4_.ui.y = _loc14_;
               _loc7_ = Math.random() * (this._tweenTime - 300) / 1000;
               TweenLite.to(_loc4_.ui,0.3,{
                  "x":_loc5_,
                  "y":_loc6_,
                  "delay":_loc7_,
                  "scaleX":1,
                  "scaleY":1,
                  "ease":Back.easeOut
               });
               // 批次6.8（方案B）：构建人物子框（plugin 角色）— 8 方位 gridOffset 环绕主角色
               var mainFighterVO:FighterVO = this._selectState == 1 ? AssisterModel.I.getAssister(_loc3_.fighterID) : FighterModel.I.getFighter(_loc3_.fighterID);
               if(mainFighterVO && mainFighterVO.pluginIDs && mainFighterVO.pluginIDs.length > 0)
               {
                  _loc4_.pluginFighters = new Vector.<SelectFighterItem>();
                  var i:int = 0;
                  while(i < mainFighterVO.pluginIDs.length)
                  {
                     var pluginId:String = mainFighterVO.pluginIDs[i];
                     if(pluginId && pluginId != "")
                     {
                        var pListItemVO:SelectCharListItemVO = new SelectCharListItemVO(_loc3_.x,_loc3_.y,pluginId,_loc3_.offset);
                        var pItem:SelectFighterItem = this.addFighterItem(pListItemVO,true,_loc4_,i);
                        if(pItem)
                        {
                           var offsets:Array = [new Point(0,-1),new Point(0,1),new Point(1,0),new Point(-1,0),new Point(1,1),new Point(-1,1),new Point(-1,-1),new Point(1,-1)];
                           var offsetRatio:Point = offsets[i % offsets.length];
                           pItem.gridOffset = offsetRatio.clone();
                           var pX:Number = _loc5_ + offsetRatio.x * STEP_X;
                           var pY:Number = _loc6_ + offsetRatio.y * STEP_Y;
                           pItem.ui.x = _loc5_;
                           pItem.ui.y = _loc6_;
                           pItem.ui.scaleX = 0;
                           pItem.ui.scaleY = 0;
                           pItem.ui.alpha = 0;
                           pItem.pendingTweenParams = {
                              "x":pX,
                              "y":pY,
                              "delay":_loc7_ + 0.05
                           };
                           pItem.pendingBack = {
                              "x":_loc5_,
                              "y":_loc6_,
                              "delay":_loc7_ + 0.05
                           };
                        }
                     }
                     i++;
                  }
                  _loc4_.updateBadge(mainFighterVO.pluginIDs.length);
               }
               else
               {
                  _loc4_.updateBadge(0);
               }
            }
            _loc2_++;
         }
      }

      // 批次6.8（方案B）：addFighterItem 扩展 — isPlugin/parentItem/pluginIndex 用于构建人物子框
      private function addFighterItem(param1:SelectCharListItemVO, isPlugin:Boolean = false, parentItem:SelectFighterItem = null, pluginIndex:int = 0) : SelectFighterItem
      {
         if(!param1.fighterID)
         {
            return null;
         }
         var _loc2_:FighterVO = this._selectState == 1 ? AssisterModel.I.getAssister(param1.fighterID) : FighterModel.I.getFighter(param1.fighterID);
         if(!_loc2_)
         {
            Debugger.log("SelectFighterStage.addFighterItem :: 未找到角色数据：" + param1.fighterID);
            return null;
         }
         var _loc5_:SelectFighterItem = new SelectFighterItem(_loc2_,param1);
         _loc5_.ui.leftFrame.visible = param1.x < 4;
         _loc5_.ui.rightFrame.visible = param1.x >= 4;
         if(GameConfig.TOUCH_MODE)
         {
            _loc5_.addEventListener("touchTap",this.selectFighterTouchHandler);
            // 批次6.9：触屏长按展开子框回调注入（plugin 子角色同样适用）
            _loc5_.onLongPress = this.touchLongPressHandler;
         }
         else
         {
            _loc5_.addEventListener("mouseOver",this.selectFighterMouseHandler);
            _loc5_.addEventListener("click",this.selectFighterMouseHandler);
            _loc5_.addEventListener("rightClick",this.selectFighterMouseHandler);
         }
         if(this._ui && this._ui.bg)
         {
            this._ui.bg.addChild(_loc5_.ui);
         }
         else
         {
            this._ui.addChild(_loc5_.ui);
         }
         var baseKey:String = param1.x + "," + param1.y;
         if(isPlugin && parentItem != null)
         {
            var pKey:String = baseKey + "." + (pluginIndex + 1);
            this._itemObj[pKey] = _loc5_;
            parentItem.pluginFighters.push(_loc5_);
         }
         else
         {
            this._itemObj[baseKey] = _loc5_;
         }
         return _loc5_;
      }
      
      private function selectFighterMouseHandler(param1:String, param2:SelectFighterItem) : void
      {
         if(!param2 || !param2.selectData)
         {
            return;
         }
         switch(param1)
         {
            case "mouseOver":
               this.doHover(param2);
               break;
            case "click":
               this.doSelect(param2);
               break;
            case "rightClick":
               this.doShow(param2);
               break;
         }
      }
      
      private function selectFighterTouchHandler(param1:String, param2:SelectFighterItem) : void
      {
         if(!param2 || !param2.selectData)
         {
            return;
         }
         var _loc3_:SelecterItemUI = null;
         if(Boolean(this._p1Slt) && Boolean(this._p1Slt.enabled))
         {
            _loc3_ = this._p1Slt;
         }
         if(!_loc3_ && (Boolean(this._p2Slt) && Boolean(this._p2Slt.enabled)))
         {
            _loc3_ = this._p2Slt;
         }
         if(!_loc3_)
         {
            return;
         }
         if(this.isHoverFighter(_loc3_,param2))
         {
            this.doSelect(param2);
         }
         else
         {
            this.doHover(param2);
         }
      }
      
      // 批次6.8（方案B）：判断目标角色是否属于当前展开的 plugin 组（含主角色本身）
      private function isBelongToPluginGroup(showingPlugin:SelectFighterItem, targetItem:SelectFighterItem) : Boolean
      {
         if(!showingPlugin) return false;
         if(showingPlugin == targetItem) return true;
         if(showingPlugin.pluginFighters)
         {
            for(var i:int = 0; i < showingPlugin.pluginFighters.length; i++)
            {
               if(showingPlugin.pluginFighters[i] == targetItem) return true;
            }
         }
         return false;
      }

      private function doHover(param1:SelectFighterItem) : void
      {
         if(Boolean(this._p1Slt) && Boolean(this._p1Slt.enabled))
         {
            // 批次6.8（方案B）：hover 到 plugin 组外角色时收起子框
            if(this.p1ShowingPlugin != null && !this.isBelongToPluginGroup(this.p1ShowingPlugin,param1))
            {
               this.p1ShowingPlugin.closePlugins();
               this.p1ShowingPlugin = null;
            }
            if(this._p1Slt.isSelected(param1.selectData.fighterID))
            {
               return;
            }
            this.moveToSelectFighter(this._p1Slt,param1);
            SoundCtrl.I.sndSelect();
            return;
         }
         if(Boolean(this._p2Slt) && Boolean(this._p2Slt.enabled))
         {
            if(this.p2ShowingPlugin != null && !this.isBelongToPluginGroup(this.p2ShowingPlugin,param1))
            {
               this.p2ShowingPlugin.closePlugins();
               this.p2ShowingPlugin = null;
            }
            if(this._p2Slt.isSelected(param1.selectData.fighterID))
            {
               return;
            }
            this.moveToSelectFighter(this._p2Slt,param1);
            SoundCtrl.I.sndSelect();
            return;
         }
      }

      // 批次6.8（方案B）：展开人物子框（右键或手柄 special 触发）
      private function doShow(param2:SelectFighterItem, pW:String = "") : void
      {
         if(!param2)
         {
            return;
         }
         if(pW == "") this.doHover(param2);
         param2.showPlugins();
         if(pW == "")
         {
            if(Boolean(this._p1Slt) && Boolean(this._p1Slt.enabled))
            {
               this.p1ShowingPlugin = param2;
               this.p1PlugPoint.x = 0;
               this.p1PlugPoint.y = 0;
            }
            else if(Boolean(this._p2Slt) && Boolean(this._p2Slt.enabled))
            {
               this.p2ShowingPlugin = param2;
               this.p2PlugPoint.x = 0;
               this.p2PlugPoint.y = 0;
            }
         }
         else if(pW == "P1")
         {
            this.p1ShowingPlugin = param2;
            this.p1PlugPoint.x = 0;
            this.p1PlugPoint.y = 0;
         }
         else if(pW == "P2")
         {
            this.p2ShowingPlugin = param2;
            this.p2PlugPoint.x = 0;
            this.p2PlugPoint.y = 0;
         }
      }

      // 批次6.9：触屏长按 → 展开子框（归属当前启用玩家）
      private function touchLongPressHandler(param1:SelectFighterItem) : void
      {
         if(!param1 || !param1.pluginFighters || param1.pluginFighters.length < 1)
         {
            return;   // 无子框的角色长按无效果
         }
         Debugger.log("[Plugin]", param1.fighterData ? param1.fighterData.id : "?", "long press expand");
         this.doShow(param1);
         SoundCtrl.I.sndConfrim();
      }

      // 批次6.8（方案B）：手柄方向键在子框网格间移动（0,0=主角色，其余=8 方位子角色）
      private function movePluginSelect(params1:SelecterItemUI, plug:String, direction:String) : void
      {
         var showingPlugin:SelectFighterItem = plug == "P1" ? this.p1ShowingPlugin : this.p2ShowingPlugin;
         if(!showingPlugin) return;
         var plugPoint:Point = plug == "P1" ? this.p1PlugPoint : this.p2PlugPoint;
         var targetOffX:int = plugPoint.x;
         var targetOffY:int = plugPoint.y;
         switch(direction)
         {
            case "up": targetOffY -= 1; break;
            case "down": targetOffY += 1; break;
            case "left": targetOffX -= 1; break;
            case "right": targetOffX += 1; break;
         }
         if(targetOffX == 0 && targetOffY == 0)
         {
            if(!params1.isSelected(showingPlugin.selectData.fighterID))
            {
               this.moveToSelectFighter(params1,showingPlugin);
               plugPoint.x = 0; plugPoint.y = 0;
               return;
            }
         }
         else if(showingPlugin.pluginFighters)
         {
            for(var j:int = 0; j < showingPlugin.pluginFighters.length; j++)
            {
               var childOff:Point = showingPlugin.pluginFighters[j].gridOffset;
               if(childOff.x == targetOffX && childOff.y == targetOffY)
               {
                  var targetChild:SelectFighterItem = showingPlugin.pluginFighters[j];
                  if(!params1.isSelected(targetChild.selectData.fighterID))
                  {
                     this.moveToSelectFighter(params1,targetChild);
                     plugPoint.x = targetOffX; plugPoint.y = targetOffY;
                     return;
                  }
                  break;
               }
            }
         }
         // 目标方位无子角色：收起子框并沿方向移动到相邻主网格
         showingPlugin.closePlugins();
         plugPoint.x = 0; plugPoint.y = 0;
         if(plug == "P1") this.p1ShowingPlugin = null;
         else this.p2ShowingPlugin = null;
         var px:int = showingPlugin.selectData.x;
         var py:int = showingPlugin.selectData.y;
         switch(direction)
         {
            case "up": this.moveSlt(params1,px,py - 1); break;
            case "down": this.moveSlt(params1,px,py + 1); break;
            case "left": this.moveSlt(params1,px - 1,py); break;
            case "right": this.moveSlt(params1,px + 1,py); break;
         }
      }

      private function doSelect(param1:SelectFighterItem) : void
      {
         if(Boolean(this._p1Slt) && Boolean(this._p1Slt.enabled))
         {
            if(this._p1Slt.isSelected(param1.selectData.fighterID))
            {
               return;
            }
            // 批次6.8（方案B）：选中角色时收起其子框
            if(this.p1ShowingPlugin)
            {
               this.p1ShowingPlugin.closePlugins();
               this.p1ShowingPlugin = null;
            }
            this._p1Slt.select(this.playerSeltBack);
            SoundCtrl.I.sndConfrim();
            return;
         }
         if(Boolean(this._p2Slt) && Boolean(this._p2Slt.enabled))
         {
            if(this._p2Slt.isSelected(param1.selectData.fighterID))
            {
               return;
            }
            if(this.p2ShowingPlugin)
            {
               this.p2ShowingPlugin.closePlugins();
               this.p2ShowingPlugin = null;
            }
            this._p2Slt.select(this.playerSeltBack);
            SoundCtrl.I.sndConfrim();
            return;
         }
      }
      
      private function getFighterItem(param1:int, param2:int) : SelectFighterItem
      {
         if(!this._itemObj)
         {
            return null;
         }
         return this._itemObj[param1 + "," + param2];
      }
      
      private function initSelecter() : void
      {
         GameInputer.enabled = true;
         if(GameMode.isVsPeople())
         {
            this.initSelecterP1();
            this.initSelecterP2();
            this._twoPlayerSelectFin = false;
         }
         else
         {
            this.initSelecterP1();
         }
      }
      
      private function initSelecterP1() : void
      {
         this._p1Slt = SelectUIFactory.createSelecter(1);
         this._p1Slt.isSelectAssist = this._selectState == 1;
         this._p1Slt.selectTimesCount = this._p1Slt.isSelectAssist ? 1 : GameMode.getSelectCount(1);
         this._ui.addChild(this._p1Slt.ui);
         this._ui.addChild(this._p1Slt.group);
         search = new BookSearch(searchCandidates,locateResult);
         _ui.addChild(search);
         focusPage(this._p1Slt,CURRENT_PAGE,0);
      }

      private function initSelecterP2() : void
      {
         this._p2Slt = SelectUIFactory.createSelecter(2);
         this._p2Slt.isSelectAssist = this._selectState == 1;
         this._p2Slt.selectTimesCount = this._p2Slt.isSelectAssist ? 1 : GameMode.getSelectCount(2);
         this._ui.addChild(this._p2Slt.ui);
         this._ui.addChild(this._p2Slt.group);
         if(search) _ui.addChild(search);
         focusPage(this._p2Slt,CURRENT_PAGE,4);
      }
      
      private function available(player:SelecterItemUI, col:int, row:int) : SelectFighterItem
      {
         var item:SelectFighterItem = getFighterItem(col,row);
         return item && !player.isSelected(item.selectData.fighterID) ? item : null;
      }

      private function focusPage(player:SelecterItemUI, page:int, start:int) : void
      {
         if(!player || !player.enabled) return;
         for(var i:int = 0; i < 32; i++)
         {
            var item:SelectFighterItem = available(player,(start + i) % 8,page * 4 + int(i / 8));
            if(item)
            {
               moveToSelectFighter(player,item);
               return;
            }
         }
         player.x = start;
         player.y = page * 4;
         player.randoms = null;
         if(player.group) player.group.visible = false;
         player.ui.visible = false;
         player.currentFighter = null;
      }

      private function turnPage(page:int, source:SelecterItemUI = null) : void
      {
         if(page < 0 || page >= TOTAL_PAGES || page == CURRENT_PAGE) return;
         if(p1ShowingPlugin) p1ShowingPlugin.closePlugins();
         if(p2ShowingPlugin) p2ShowingPlugin.closePlugins();
         p1ShowingPlugin = p2ShowingPlugin = null;
         CURRENT_PAGE = page;
         updatePageControls();
         _ui.bg.mouseChildren = false;
         if(_p1Slt != source) focusPage(_p1Slt,page,0);
         if(_p2Slt != source) focusPage(_p2Slt,page,4);
      }

      private function updatePageControls() : void
      {
         // 底图已画有原色熊爪，仅在可以翻页时覆盖彩色按钮。
         _ui.up.visible = CURRENT_PAGE > 0;
         _ui.down.visible = CURRENT_PAGE + 1 < TOTAL_PAGES;
         pageLabel.text = _curListConfig.list.length ? (CURRENT_PAGE + 1) + " / " + TOTAL_PAGES : "暂无角色";
      }

      private function pageClick(event:Event) : void
      {
         if(!GameInputer.enabled || !_itemObj || GameUI.showingDialog()) return;
         // 同一次触摸的合成 click 在滑动结束前被拦截。
         if(_ui.bg.y != -CURRENT_PAGE * PAGE_HEIGHT) return;
         turnPage(CURRENT_PAGE + (event.currentTarget == _ui.down ? 1 : -1));
      }

      private function moveSlt(player:SelecterItemUI, col:int, row:int) : Boolean
      {
         if(_ui.bg.y != -CURRENT_PAGE * PAGE_HEIGHT) return false;
         var dx:int = col - player.x;
         var dy:int = row - player.y;
         var rows:int = TOTAL_PAGES * 4;
         var item:SelectFighterItem;
         // 横向在同一行循环。纵向优先同列，短行回退到最近的可选格。
         for(var i:int = 0; i < (dy ? rows : 8); i++)
         {
            var y:int = row + i * dy;
            // 上下到书的首尾即停止，末屏空行也不能回绕。
            if(y < 0 || y >= rows) return false;
            var x:int = (col + i * dx + 8) % 8;
            item = available(player,x,y);
            if(!item && dy)
            {
               for(var d:int = 1; d < 8 && !item; d++)
               {
                  item = available(player,x-d,y);
                  if(!item) item = available(player,x+d,y);
               }
            }
            if(item)
            {
               turnPage(int(y / 4),player);
               moveToSelectFighter(player,item);
               return true;
            }
         }
         return false;
      }

      private function isHoverFighter(param1:SelecterItemUI, param2:SelectFighterItem) : Boolean
      {
         if(param1.x != param2.selectData.x || param1.y != param2.selectData.y)
         {
            return false;
         }
         // 2026-09-29 扩展格触屏修复：扩展格创建时复用主角色网格坐标（批次6.8），
         // 坐标相同时若 param2 不是自己坐标格的格子主（_itemObj["x,y"] 里存的是主角色），
         // 说明它是扩展格 → 必须再校验 fighterVO 身份，否则点扩展格会误判"已悬停"，
         // 直接 doSelect 选中光标上的主角色。普通格子（含随机角色）不受影响。
         if(this._itemObj && this._itemObj[param2.selectData.x + "," + param2.selectData.y] != param2)
         {
            return param1.currentFighter == param2.fighterData;
         }
         return true;
      }
      
      private function moveToSelectFighter(param1:SelecterItemUI, param2:SelectFighterItem) : void
      {
         param1.ui.visible = true;
         if(param1.group) param1.group.visible = true;
         param1.randoms = null;
         param1.x = param2.selectData.x;
         param1.y = param2.selectData.y;
         // 考虑背景容器的偏移，确保选择框正确跟随角色
         var bgOffsetY:Number = 0;
         if(this._ui && this._ui.bg && this._ui.bg.hasOwnProperty("y"))
         {
            bgOffsetY = this._ui.bg.y;
         }
         param1.moveTo(param2.ui.x,param2.ui.y + bgOffsetY);
         param1.currentFighter = param2.fighterData;
         if(Boolean(param1.group))
         {
            param1.group.updateFighter(param1.currentFighter);
         }
         this.checkRandom(param1);
      }
      
      private function checkRandom(param1:SelecterItemUI) : Boolean
      {
         var slt:SelecterItemUI = null;
         slt = param1;
         if(slt.currentFighter.id.indexOf("random") != -1)
         {
            switch(this._selectState)
            {
               case 0:
                  slt.randoms = FighterModel.I.getFighters(slt.currentFighter.comicType,function(param1:FighterVO):Boolean
                  {
                     return param1.id.indexOf("random") == -1 && Boolean(GameLogic.canSelectFighter(param1.id)) && !slt.selectVO.isSelected(param1.id);
                  });
                  break;
               case 1:
                  slt.randoms = AssisterModel.I.getAssisters(slt.currentFighter.comicType,function(param1:FighterVO):Boolean
                  {
                     return param1.id.indexOf("random") == -1 && Boolean(GameLogic.canSelectAssist(param1.id));
                  });
                  break;
               default:
                  return false;
            }
            slt.randFrame = 0;
            this.renderRandom(slt);
            return true;
         }
         return false;
      }
      
      private function renderRandom(param1:SelecterItemUI) : void
      {
         if(Boolean(param1.randoms))
         {
            if(param1.randFrame > 0)
            {
               param1.randFrame = 0;
               return;
            }
            ++param1.randFrame;
            param1.currentFighter = KyoRandom.getRandomInArray(param1.randoms,false);
            if(Boolean(param1.group))
            {
               param1.group.updateFighter(param1.currentFighter);
            }
         }
      }
      
      private function render() : void
      {
         if(search && search.opened) return;
         if(_itemObj)
         {
            var targetY:Number = -CURRENT_PAGE * PAGE_HEIGHT;
            _ui.bg.y += Math.max(-100,Math.min(100,targetY - _ui.bg.y));
            _ui.bg.mouseChildren = _ui.bg.y == targetY;
            syncCursor(_p1Slt,p1ShowingPlugin);
            syncCursor(_p2Slt,p2ShowingPlugin);
            if(_ui.bg.y != targetY) return;
         }

         var _loc1_:String = null;
         if(GameInputer.back(1))
         {
            if(GameUI.showingDialog())
            {
               GameUI.closeConfrim();
            }
            else
            {
               GameUI.confrim("BACK TITLE?","返回到主菜单？",MainGame.I.goMenu);
            }
         }
         if(GameUI.showingDialog())
         {
            return;
         }
         if(Boolean(this._p1Slt) && Boolean(this._p1Slt.enabled))
         {
            // 批次6.8（方案B）：子框展开时方向键走 movePluginSelect 子框导航
            var plugP1:String = this.p1ShowingPlugin != null ? "P1" : "";
            this.renderRandom(this._p1Slt);
            _loc1_ = this._p1Slt.inputType;
            if(GameInputer.up(_loc1_,1))
            {
               if(plugP1 == "") this.moveSlt(this._p1Slt,this._p1Slt.x,this._p1Slt.y - 1);
               else this.movePluginSelect(this._p1Slt,plugP1,"up");
               SoundCtrl.I.sndSelect();
            }
            if(GameInputer.down(_loc1_,1))
            {
               if(plugP1 == "") this.moveSlt(this._p1Slt,this._p1Slt.x,this._p1Slt.y + 1);
               else this.movePluginSelect(this._p1Slt,plugP1,"down");
               SoundCtrl.I.sndSelect();
            }
            if(GameInputer.left(_loc1_,1))
            {
               if(plugP1 == "") this.moveSlt(this._p1Slt,this._p1Slt.x - 1,this._p1Slt.y);
               else this.movePluginSelect(this._p1Slt,plugP1,"left");
               SoundCtrl.I.sndSelect();
            }
            if(GameInputer.right(_loc1_,1))
            {
               if(plugP1 == "") this.moveSlt(this._p1Slt,this._p1Slt.x + 1,this._p1Slt.y);
               else this.movePluginSelect(this._p1Slt,plugP1,"right");
               SoundCtrl.I.sndSelect();
            }
            if(this._p1Slt.currentFighter && GameInputer.select(_loc1_,1))
            {
               this._p1Slt.select(this.playerSeltBack);
               // 批次6.8（方案B）：选中后收起子框
               if(this.p1ShowingPlugin)
               {
                  this.p1ShowingPlugin.closePlugins();
                  this.p1ShowingPlugin = null;
               }
               SoundCtrl.I.sndConfrim();
            }
            // 批次6.8（方案B）：手柄 special（LB）展开当前选中角色的子框
            if(plugP1 == "" && GameInputer.special(_loc1_,1))
            {
               var tarP1:String = this._p1Slt.x + "," + this._p1Slt.y;
               this.doShow(this._itemObj[tarP1],_loc1_);
               SoundCtrl.I.sndConfrim();
            }
         }
         if(Boolean(this._p2Slt) && Boolean(this._p2Slt.enabled))
         {
            _loc1_ = this._p2Slt.inputType;
            var plugP2:String = this.p2ShowingPlugin != null ? "P2" : "";
            this.renderRandom(this._p2Slt);
            if(GameInputer.up(_loc1_,1))
            {
               if(plugP2 == "") this.moveSlt(this._p2Slt,this._p2Slt.x,this._p2Slt.y - 1);
               else this.movePluginSelect(this._p2Slt,plugP2,"up");
               SoundCtrl.I.sndSelect();
            }
            if(GameInputer.down(_loc1_,1))
            {
               if(plugP2 == "") this.moveSlt(this._p2Slt,this._p2Slt.x,this._p2Slt.y + 1);
               else this.movePluginSelect(this._p2Slt,plugP2,"down");
               SoundCtrl.I.sndSelect();
            }
            if(GameInputer.left(_loc1_,1))
            {
               if(plugP2 == "") this.moveSlt(this._p2Slt,this._p2Slt.x - 1,this._p2Slt.y);
               else this.movePluginSelect(this._p2Slt,plugP2,"left");
               SoundCtrl.I.sndSelect();
            }
            if(GameInputer.right(_loc1_,1))
            {
               if(plugP2 == "") this.moveSlt(this._p2Slt,this._p2Slt.x + 1,this._p2Slt.y);
               else this.movePluginSelect(this._p2Slt,plugP2,"right");
               SoundCtrl.I.sndSelect();
            }
            if(this._p2Slt.currentFighter && GameInputer.select(_loc1_,1))
            {
               this._p2Slt.select(this.playerSeltBack);
               if(this.p2ShowingPlugin)
               {
                  this.p2ShowingPlugin.closePlugins();
                  this.p2ShowingPlugin = null;
               }
               SoundCtrl.I.sndConfrim();
            }
            // 批次6.8（方案B）：手柄 special（LB）展开当前选中角色的子框
            if(plugP2 == "" && GameInputer.special(_loc1_,1))
            {
               var tarP2:String = this._p2Slt.x + "," + this._p2Slt.y;
               this.doShow(this._itemObj[tarP2],_loc1_);
               SoundCtrl.I.sndConfrim();
            }
         }
         if(Boolean(this._mapSelectUI) && Boolean(this._mapSelectUI.enabled))
         {
            _loc1_ = this._mapSelectUI.inputType;
            if(GameInputer.left(_loc1_,1))
            {
               this._mapSelectUI.prev();
               SoundCtrl.I.sndSelect();
            }
            if(GameInputer.right(_loc1_,1))
            {
               this._mapSelectUI.next();
               SoundCtrl.I.sndSelect();
            }
            if(GameInputer.select(_loc1_,1))
            {
               this._mapSelectUI.select(this.onMapSelect);
               SoundCtrl.I.sndConfrim();
            }
         }
      }
      
      public function get p1SelectFinish() : Boolean
      {
         return Boolean(this._p1Slt) && Boolean(this._p1Slt.selectFinish());
      }
      
      public function get p2SelectFinish() : Boolean
      {
         return Boolean(this._p2Slt) && Boolean(this._p2Slt.selectFinish());
      }
      
      public function setSelect(param1:int, param2:Array) : void
      {
         var _loc3_:SelecterItemUI = param1 == 1 ? this._p1Slt : this._p2Slt;
         _loc3_.setCurrentSelect(param2);
         _loc3_.removeSelecter();
         SoundCtrl.I.sndConfrim();
      }
      
      private function playerSeltBack(param1:SelecterItemUI) : void
      {
         var _loc2_:SelecterItemUI = null;
         var _loc3_:int = 0;
         if(param1.selectFinish())
         {
            if(GameMode.isVsPeople())
            {
               GameEvent.dispatchEvent("SELECT_FIGHTER_STEP",param1.getCurrentSelectes());
               _loc2_ = param1 == this._p1Slt ? this._p2Slt : this._p1Slt;
               if(Boolean(_loc2_) && Boolean(_loc2_.selectFinish()) && !this._twoPlayerSelectFin)
               {
                  this._twoPlayerSelectFin = true;
                  if(!AUTO_FINISH)
                  {
                     return;
                  }
                  this.nextStep();
               }
            }
            else
            {
               this.nextStep();
            }
            param1.destory();
         }
         else if(!param1.randoms)
         {
            _loc3_ = param1 == this._p1Slt ? 1 : -1;
            if(!this.moveSlt(param1,param1.x + _loc3_,param1.y))
            {
               this.moveSlt(param1,param1.x,param1.y + 1);
            }
         }
      }
      
      /**
       * 换人模式（TAG）专用：本模式不使用召唤辅助，因此跳过辅助选择环节，
       * 清掉残留的辅助 ID 后直接进地图选择（否则 LoadingState 仍会去加载辅助资源，
       * 而 GameRunFighterGroup.fuzhu 在上场时是 null，属于白加载 + 空引用风险）。
       */
      private function skipAssistToMap() : void
      {
         Debugger.log("[TAG] 跳过辅助选择环节");
         if(Boolean(GameData.I.p1Select))
         {
            GameData.I.p1Select.fuzhu = null;
         }
         if(Boolean(GameData.I.p2Select))
         {
            GameData.I.p2Select.fuzhu = null;
         }
         this.fadOutList(this.initMap);
         this._curStep = 5;
      }

      public function nextStep() : void
      {
         switch(this._curStep)
         {
            case 0:
               this.initFighter();
               this._curStep = 1;
               break;
            case 1:
               if(GameMode.isVsCPU())
               {
                  this._p1Slt.removeSelecter();
                  this._p1Slt.enabled = false;
                  this.initSelecterP2();
                  this._p2Slt.inputType = "P1";
                  this._curStep = 2;
               }
               else if(GameMode.isTagMode())
               {
                  this.skipAssistToMap();
               }
               else
               {
                  this.fadOutList(this.initAssist);
                  this._curStep = 3;
               }
               break;
            case 2:
               if(GameMode.isTagMode())
               {
                  this.skipAssistToMap();
               }
               else
               {
                  this.fadOutList(this.initAssist);
                  this._curStep = 3;
               }
               break;
            case 3:
               if(GameMode.isVsCPU())
               {
                  this._p1Slt.removeSelecter();
                  this._p1Slt.enabled = false;
                  this.initSelecterP2();
                  this._p2Slt.inputType = "P1";
                  this._curStep = 4;
               }
               else if(Boolean(GameMode.isVsCPU()) || Boolean(GameMode.isVsPeople()))
               {
                  this.fadOutList(this.initMap);
                  this._curStep = 5;
               }
               else
               {
                  this.startAcradeGame();
               }
               break;
            case 4:
               this._curStep = 5;
               this.fadOutList(this.initMap);
               break;
            case 5:
               this.selectFinish();
         }
      }
      
      private function initMap() : void
      {
         var oldX:Number = NaN;
         var oldY:Number = NaN;
         pageLabel.visible = _ui.up.visible = _ui.down.visible = false;
         Debugger.log("选择地图");
         MainGame.I.stage.dispatchEvent(new DataEvent("5d_message",false,false,JSON.stringify(["select_map"])));
         this.clear();
         GameInputer.enabled = false;
         this._mapSelectUI = new MapSelectUI();
         this._ui.addChild(this._mapSelectUI);
         oldX = Number(this._mapSelectUI.x);
         oldY = Number(this._mapSelectUI.y);
         this._mapSelectUI.scaleX = 0;
         this._mapSelectUI.scaleY = 0;
         this._mapSelectUI.x = GameConfig.GAME_SIZE.x / 2;
         this._mapSelectUI.y = GameConfig.GAME_SIZE.y / 2;
         TweenLite.to(this._mapSelectUI,0.3,{
            "x":oldX,
            "y":oldY,
            "scaleX":1,
            "scaleY":1,
            "ease":Back.easeOut,
            "onComplete":function():void
            {
               if(Boolean(_mapSelectUI))
               {
                  _mapSelectUI.addMouseEvents(mapPrevHandler,mapNextHandler,mapConfrimHandler);
                  _mapSelectUI.inputType = "P1";
                  _mapSelectUI.enabled = true;
               }
               GameInputer.enabled = true;
            }
         });
      }
      
      private function mapPrevHandler() : void
      {
         this._mapSelectUI.prev();
      }
      
      private function mapNextHandler() : void
      {
         this._mapSelectUI.next();
      }
      
      private function mapConfrimHandler() : void
      {
         this._mapSelectUI.select(this.onMapSelect);
      }
      
      private function onMapSelect() : void
      {
         this.nextStep();
      }
      
      private function startAcradeGame() : void
      {
         MessionModel.I.initMession();
         this.selectFinish();
      }
      
      private function selectFinish() : void
      {
         GameEvent.dispatchEvent("SELECT_FIGHTER_FINISH");
         if(!AUTO_FINISH)
         {
            return;
         }
         this.goLoadGame();
         MainGame.I.stage.dispatchEvent(new DataEvent("5d_message",false,false,JSON.stringify(["select_finish"])));
      }
      
      public function goLoadGame() : void
      {
         Debugger.log("开始游戏");
         StateCtrl.I.transIn(MainGame.I.loadGame);
      }
      
      public function afterBuild() : void
      {
      }

      private function activePlayer():SelecterItemUI
      {
         if(_p1Slt && _p1Slt.enabled) return _p1Slt;
         return _p2Slt && _p2Slt.enabled ? _p2Slt : null;
      }

      private function searchCandidates():Array
      {
         var player:SelecterItemUI = activePlayer();
         if(!player || !GameInputer.enabled || GameUI.showingDialog() ||
            _ui.bg.y != -CURRENT_PAGE * PAGE_HEIGHT) return null;
         var entries:Array = [];
         for each(var data:SelectCharListItemVO in _curListConfig.list)
         {
            var cell:SelectFighterItem = getFighterItem(data.x,data.y);
            if(!cell) continue;
            if(!player.isSelected(data.fighterID)) entries.push({item:cell,owner:null});
            if(cell.pluginFighters)
            {
               for each(var child:SelectFighterItem in cell.pluginFighters)
               {
                  if(!player.isSelected(child.fighterData.id)) entries.push({item:child,owner:cell});
               }
            }
         }
         return entries;
      }

      private function locateResult(item:SelectFighterItem, owner:SelectFighterItem):void
      {
         var player:SelecterItemUI = activePlayer();
         if(!player || player.isSelected(item.fighterData.id)) return;
         var old:SelectFighterItem = player == _p1Slt ? p1ShowingPlugin : p2ShowingPlugin;
         if(old)
         {
            old.closePlugins();
            if(player == _p1Slt) p1ShowingPlugin = null;
            else p2ShowingPlugin = null;
         }
         turnPage(int(item.selectData.y / 4),player);
         // 搜索可跨越许多屏，直接定位，避免逐屏滚动。
         _ui.bg.y = -CURRENT_PAGE * PAGE_HEIGHT;
         if(owner)
         {
            doShow(owner,player == _p1Slt ? "P1" : "P2");
            var offset:Point = player == _p1Slt ? p1PlugPoint : p2PlugPoint;
            offset.x = item.gridOffset.x;
            offset.y = item.gridOffset.y;
            searchChild = item;
            searchPlayer = player;
         }
         moveToSelectFighter(player,item);
      }

      private function syncCursor(player:SelecterItemUI, plugin:SelectFighterItem) : void
      {
         if(!player || !player.enabled || !player.currentFighter) return;
         if(searchPlayer == player && searchChild)
         {
            if(plugin && searchChild.fighterData == player.currentFighter)
            {
               player.moveTo(searchChild.ui.x,searchChild.ui.y + _ui.bg.y);
               return;
            }
            searchChild = null;
            searchPlayer = null;
         }
         if(plugin) return;
         var item:SelectFighterItem = getFighterItem(player.x,player.y);
         if(item) player.moveTo(item.ui.x,item.ui.y + _ui.bg.y);
      }

      private function initPagination() : void
      {
         pageLabel = new TextField();
         pageLabel.defaultTextFormat = new TextFormat("_sans",16,0x634431,true,null,null,null,null,"center");
         pageLabel.mouseEnabled = pageLabel.selectable = false;
         pageLabel.x = 591;
         pageLabel.y = 90;
         pageLabel.width = 98;
         pageLabel.height = 26;
         _ui.addChild(pageLabel);
         for each(var button:DisplayObject in [_ui.up,_ui.down])
         {
            button.addEventListener(TouchEvent.TOUCH_TAP,pageClick);
            button.addEventListener(MouseEvent.CLICK,pageClick);
         }
      }

      public function destory(param1:Function = null) : void
      {
         for each(var button:DisplayObject in [_ui.up,_ui.down])
         {
            button.removeEventListener(TouchEvent.TOUCH_TAP,pageClick);
            button.removeEventListener(MouseEvent.CLICK,pageClick);
         }
         this.clear();
         GameRender.remove(this.render);
         GameInputer.enabled = false;
         SoundCtrl.I.BGM(null);
         GameUI.closeConfrim();
      }
   }
}

