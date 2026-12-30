package net.play5d.game.bvn.ui.select
{
   import flash.display.*;
   import flash.events.*;
   import flash.geom.Point;
   import flash.text.*;
   import flash.ui.Keyboard;
   import flash.utils.getTimer;
   import net.play5d.game.bvn.GameConfig;
   import net.play5d.game.bvn.ctrl.AssetManager;
   import net.play5d.game.bvn.mob.GameInterfaceManager;

   // 只保留当前选人阶段的真实格子。跳转交给舞台处理，不在这里确认选人。
   public class BookSearch extends Sprite
   {
      private const field:TextField = new TextField();
      private const panel:Sprite = new Sprite();
      private const opener:Sprite = new Sprite();
      private const shield:Sprite = new Sprite();
      private const rows:int = 5;
      private var candidates:Array;
      private var results:Array = [];
      private var cursor:int;
      private var collect:Function;
      private var jump:Function;
      private var host:Stage;
      private var lastTap:int = -1000;
      public var opened:Boolean;

      public function BookSearch(source:Function, locate:Function)
      {
         collect = source;
         jump = locate;
         addChild(opener);
         addChild(shield);
         addChild(field);
         addChild(panel);
         rect(opener,120,85,177,31,0,0.01);
         label(opener,"搜索角色",153,90,138,14,0x805B44);
         opener.mouseChildren = false;
         opener.buttonMode = true;
         rect(shield,0,0,800,600,0,0.01);
         field.defaultTextFormat = new TextFormat("_sans",15,0x513728);
         field.x = 152;
         field.y = 89;
         field.width = 140;
         field.height = 26;
         field.maxChars = 64;
         field.addEventListener(Event.CHANGE,filterItems);
         panel.x = 120;
         panel.y = 119;
         addEventListener(MouseEvent.CLICK,activate);
         addEventListener(TouchEvent.TOUCH_TAP,activate);
         addEventListener(Event.ADDED_TO_STAGE,attach);
         addEventListener(Event.REMOVED_FROM_STAGE,detach);
         close();
      }

      private function attach(e:Event):void
      {
         host = stage;
         host.addEventListener(KeyboardEvent.KEY_DOWN,onKey,true,1000);
         host.addEventListener(KeyboardEvent.KEY_DOWN,onKey,false,1000);
      }

      private function detach(e:Event):void
      {
         if(!host) return;
         close();
         host.removeEventListener(KeyboardEvent.KEY_DOWN,onKey,true);
         host.removeEventListener(KeyboardEvent.KEY_DOWN,onKey);
         host = null;
      }

      private function onKey(e:KeyboardEvent):void
      {
         var shortcuts:Boolean = !GameConfig.IS_MOBILE && GameInterfaceManager.config &&
                                 GameInterfaceManager.config.ENABLE_KEYBOARD;
         if(!opened)
         {
            if(!shortcuts || e.keyCode != Keyboard.R || !visible) return;
            e.stopImmediatePropagation();
            e.preventDefault();
            open();
            return;
         }
         e.stopImmediatePropagation();
         if(!shortcuts) return;
         switch(e.keyCode)
         {
            case Keyboard.ESCAPE: close(); break;
            case Keyboard.UP: move(-1); break;
            case Keyboard.DOWN: move(1); break;
            case Keyboard.ENTER: choose(cursor); break;
            default: return;
         }
         e.preventDefault();
      }

      private function activate(e:Event):void
      {
         if(e is TouchEvent) lastTap = getTimer();
         else if(getTimer() - lastTap < 350) return;
         if(e.target == opener) open();
         else if(e.target == shield) close();
         else if(e.target.name == "prev") move(-rows);
         else if(e.target.name == "next") move(rows);
         else if(e.target.name.indexOf("hit_") == 0) choose(int(e.target.name.substr(4)));
      }

      private function open():void
      {
         candidates = collect();
         if(!candidates || !host) return;
         opener.visible = false;
         field.type = TextFieldType.INPUT;
         field.selectable = true;
         field.needsSoftKeyboard = GameConfig.IS_MOBILE;
         opened = field.visible = shield.visible = panel.visible = true;
         field.text = "";
         filterItems();
         host.focus = field;
         if(GameConfig.IS_MOBILE) field.requestSoftKeyboard();
      }

      public function close():void
      {
         // 隐藏不会取消输入资格。只交还自己的焦点，避免抢走其他输入框的焦点。
         field.needsSoftKeyboard = false;
         if(host && host.focus == field) host.focus = host;
         field.type = TextFieldType.DYNAMIC;
         field.selectable = false;
         opened = field.visible = shield.visible = panel.visible = false;
         opener.visible = true;
         candidates = null;
         results = [];
         panel.removeChildren();
      }

      private function choose(index:int):void
      {
         if(!results[index]) return;
         var choice:Object = results[index];
         close();
         jump(choice.item,choice.owner);
      }

      private function filterItems(e:Event = null):void
      {
         if(!opened) return;
         var query:String = normalize(field.text);
         var partial:Array = [];
         results = [];
         cursor = 0;
         if(query)
         {
            for each(var entry:Object in candidates)
            {
               var id:String = normalize(entry.item.fighterData.id);
               var title:String = normalize(entry.item.fighterData.name);
               if(id == query || title == query) results.push(entry);
               else if(id.indexOf(query) >= 0 || title.indexOf(query) >= 0) partial.push(entry);
            }
            results = results.concat(partial);
         }
         draw();
      }

      private function normalize(value:String):String
      {
         return (value || "").toLowerCase().replace(/\s+/g,"");
      }

      private function move(delta:int):void
      {
         if(!results.length) return;
         cursor = Math.max(0,Math.min(results.length-1,cursor+delta));
         draw();
      }

      private function draw():void
      {
         panel.removeChildren();
         panel.graphics.clear();
         var first:int = int(cursor / rows) * rows;
         var count:int = Math.min(rows,results.length-first);
         rect(panel,0,0,350,38+count*49,0x795139);
         rect(panel,2,2,346,34+count*49,0xFFF7E7);
         var hint:String = normalize(field.text) ? "没有匹配的角色" : "输入角色名或 ID";
         label(panel,count ? (cursor+1)+" / "+results.length : hint,12,7,190,14,0x714E35);
         if(first > 0) control("prev","上一组",202);
         if(first+count < results.length) control("next","下一组",273);
         for(var i:int=0;i<count;i++)
         {
            var entry:Object = results[first+i];
            var item:SelectFighterItem = entry.item;
            var row:Sprite = new Sprite();
            row.name = "hit_"+(first+i);
            row.mouseChildren = false;
            row.buttonMode = true;
            row.y = 35 + i*49;
            panel.addChild(row);
            rect(row,4,0,342,48,first+i==cursor ? 0xFFDA93 : 0xFFF1D8);
            var face:DisplayObject = AssetManager.I.getFighterFace(item.fighterData,new Point(40,40));
            if(face) { face.x = 10; face.y = 4; row.addChild(face); }
            var title:String = item.fighterData.name || item.fighterData.id;
            if(entry.owner) title += " · 属于 " + entry.owner.fighterData.name;
            label(row,title,56,2,283,15,0x462D20);
            label(row,item.fighterData.id,56,24,283,12,0x845739);
         }
      }

      private function control(key:String,caption:String,x0:int):void
      {
         var btn:Sprite = new Sprite();
         btn.name = key;
         btn.buttonMode = true;
         btn.mouseChildren = false;
         panel.addChild(btn);
         rect(btn,x0,4,68,29,0x855335);
         label(btn,caption,x0+11,7,56,14,0xFFFFFF);
      }

      private function rect(target:Sprite,x0:int,y0:int,w:int,h:int,color:uint,alpha:Number=1):void
      {
         target.graphics.beginFill(color,alpha);
         target.graphics.drawRoundRect(x0,y0,w,h,8,8);
         target.graphics.endFill();
      }

      private function label(target:Sprite,value:String,x0:int,y0:int,w:int,size:int,color:uint):void
      {
         var text:TextField = new TextField();
         text.defaultTextFormat = new TextFormat("_sans",size,color);
         text.mouseEnabled = text.selectable = false;
         text.x = x0;
         text.y = y0;
         text.width = w;
         text.height = size+8;
         text.text = value;
         target.addChild(text);
      }
   }
}
