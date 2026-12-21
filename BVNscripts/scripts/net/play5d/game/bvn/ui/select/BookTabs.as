package net.play5d.game.bvn.ui.select
{
   import flash.display.*;
   import flash.events.*;
   import flash.geom.*;
   import flash.text.*;
   import flash.ui.Keyboard;
   import flash.utils.getTimer;
   import net.play5d.game.bvn.ctrl.AssetManager;

   public class BookTabs extends Sprite
   {
      private static const COUNT:int = 4;
      private var tabs:Array;
      private var change:Function;
      private var active:int = 0;
      private var first:int = 0;
      private var lastTap:int = -1000;
      private var normal:BitmapData;
      private var selected:BitmapData;
      private var buttons:Array = [];
      private var caption:TextField = new TextField();
      private var prev:Sprite;
      private var next:Sprite;

      public function BookTabs(host:MovieClip, entries:Array, choose:Function)
      {
         tabs = entries;
         change = choose;
         splitBook(host);
         for(var i:int = 0; i < tabs.length; ++i)
         {
            var button:Sprite = makeButton(String(i),tabs[i].label);
            buttons.push(button);
            loadIcon(button,tabs[i].icon);
         }
         prev = arrow("prev",-1);
         next = arrow("next",1);
         prev.x = 28;
         next.x = 352;
         caption.defaultTextFormat = new TextFormat("_sans",15,0x634431,true,null,null,null,null,"center");
         caption.mouseEnabled = caption.selectable = false;
         caption.width = 150;
         caption.height = 25;
         caption.y = 90;
         addChild(caption);
         refresh();
         addEventListener(MouseEvent.CLICK,clickTab);
         addEventListener(TouchEvent.TOUCH_TAP,clickTab);
         addEventListener(Event.ADDED_TO_STAGE,attach);
         addEventListener(Event.REMOVED_FROM_STAGE,detach);
      }

      private var hostStage:Stage;

      private function attach(e:Event):void
      {
         hostStage = stage;
         // 搜索框的键盘监听优先级为 1000，先让它处理输入。
         hostStage.addEventListener(KeyboardEvent.KEY_DOWN,onKey,true,900);
         hostStage.addEventListener(KeyboardEvent.KEY_DOWN,onKey,false,900);
      }

      private function detach(e:Event):void
      {
         if(!hostStage) return;
         hostStage.removeEventListener(KeyboardEvent.KEY_DOWN,onKey,true);
         hostStage.removeEventListener(KeyboardEvent.KEY_DOWN,onKey);
         hostStage = null;
      }

      private function onKey(e:KeyboardEvent):void
      {
         if(!visible || e.ctrlKey || e.altKey || e.shiftKey) return;
         if(e.target is TextField && TextField(e.target).type == TextFieldType.INPUT) return;
         if(e.keyCode < Keyboard.NUMBER_0 || e.keyCode > Keyboard.NUMBER_9) return;
         var index:int = e.keyCode == Keyboard.NUMBER_0 ? 9 : int(e.keyCode) - Keyboard.NUMBER_1;
         if(index >= tabs.length) return;
         e.stopImmediatePropagation();
         e.preventDefault();
         chooseTab(index);
      }

      private function chooseTab(index:int):void
      {
         if(active != index && !change(tabs[index].roster)) return;
         first = int(index / COUNT) * COUNT;
         active = index;
         refresh();
      }

      // stg_select 的书本是 bg 后面的独立 Shape。只采样一次，保留天空和翻页按钮。
      private function splitBook(host:MovieClip):void
      {
         var index:int = host.getChildIndex(host["bg"]) - 1;
         if(index < 0) return;
         var book:Shape = host.getChildAt(index) as Shape;
         if(!book || book.width != 776 || book.height != 528) return;
         var pixels:BitmapData = new BitmapData(800,550,true,0);
         pixels.draw(book);
         selected = slice(pixels,93);
         normal = slice(pixels,158);
         // 用书签右侧的空白封皮接回上沿，避开下方纸页和中间书脊。
         var strip:Rectangle = new Rectangle(355,20,1,42);
         for(var col:int = 91; col <= 348; ++col)
         {
            strip.x = 350 + col % 18;
            pixels.copyPixels(pixels,strip,new Point(col,20));
         }
         // 纸张的上边沿略有弧度，从各列正下方延伸，避免重复横切产生锯齿。
         pixels.copyPixels(pixels,new Rectangle(91,66,258,4),new Point(91,62));
         book.visible = false;
         host.addChildAt(new Bitmap(pixels),index);
      }

      private function slice(source:BitmapData, left:int):BitmapData
      {
         var plate:BitmapData = new BitmapData(62,45,true,0);
         plate.copyPixels(source,new Rectangle(left,21,62,45),new Point());
         // 去掉原图标，保留两侧描边和纵向明暗。
         for(var col:int = 17; col < 45; ++col)
            plate.copyPixels(plate,new Rectangle(15,13,1,30),new Point(col,13));
         return plate;
      }

      private function arrow(key:String, direction:int):Sprite
      {
         var button:Sprite = makeButton(key,"");
         var tip:Shape = new Shape();
         tip.graphics.beginFill(0x65422c);
         tip.graphics.moveTo(31 + 8*direction,26);
         tip.graphics.lineTo(31 - 6*direction,18);
         tip.graphics.lineTo(31 - 6*direction,34);
         tip.graphics.endFill();
         button.addChild(tip);
         return button;
      }

      private function makeButton(key:String, title:String):Sprite
      {
         var button:Sprite = new Sprite();
         button.name = key;
         button.mouseChildren = false;
         button.buttonMode = true;
         button.y = 21;
         button.addChild(new Bitmap(normal));
         var label:TextField = new TextField();
         label.defaultTextFormat = new TextFormat("_sans",15,0x583723,true,null,null,null,null,"center");
         label.width = 58;
         label.height = 25;
         label.x = 2;
         label.y = 15;
         label.selectable = false;
         label.text = title;
         if(label.textWidth > 54) label.scaleX = 54 / label.textWidth;
         label.x = (62 - label.width) / 2;
         button.addChild(label);
         for each(var type:String in [MouseEvent.MOUSE_DOWN,MouseEvent.MOUSE_UP,MouseEvent.ROLL_OUT,
                                      TouchEvent.TOUCH_BEGIN,TouchEvent.TOUCH_END,TouchEvent.TOUCH_OUT])
            button.addEventListener(type,press);
         addChild(button);
         return button;
      }

      private function press(e:Event):void
      {
         var down:Boolean = e.type == MouseEvent.MOUSE_DOWN || e.type == TouchEvent.TOUCH_BEGIN;
         var button:Sprite = Sprite(e.currentTarget);
         button.alpha = down ? 0.75 : 1;
         button.y = down ? 23 : 21;
      }

      private function loadIcon(button:Sprite, url:String):void
      {
         if(!url || url.indexOf("assets/category/") != 0 || url.indexOf("..") >= 0 ||
            url.indexOf(":") >= 0 || !/\.(png|jpg|jpeg|gif)$/i.test(url)) return;
         AssetManager.I.loadBitmap(url,function(image:DisplayObject):void {
            if(!(image is Bitmap) || !image.width || !image.height) return;
            Bitmap(image).smoothing = true;
            image.scaleX = image.scaleY = Math.min(28/image.width,26/image.height);
            image.x = (62 - image.width) / 2;
            image.y = 27 - image.height / 2;
            button.getChildAt(1).visible = false;
            button.addChild(image);
         },function():void { /* 保留名称 */ });
      }

      private function refresh():void
      {
         for(var i:int = 0; i < buttons.length; ++i)
         {
            var button:Sprite = buttons[i];
            button.x = 93 + (i - first)*65;
            button.visible = i >= first && i < first + COUNT;
            Bitmap(button.getChildAt(0)).bitmapData = i == active ? selected : normal;
         }
         caption.text = tabs[active].label;
         caption.scaleX = Math.min(1,145 / Math.max(1,caption.textWidth));
         caption.x = 483 - caption.width / 2;
         prev.visible = first > 0;
         next.visible = first + COUNT < tabs.length;
      }

      private function clickTab(e:Event):void
      {
         if(getTimer() - lastTap < 250) return;
         if(e.type == TouchEvent.TOUCH_TAP) lastTap = getTimer();
         var key:String = e.target.name;
         if(key == "prev") first = Math.max(0,first - COUNT);
         else if(key == "next") first = Math.min(int((tabs.length - 1) / COUNT)*COUNT,first + COUNT);
         else
         {
            chooseTab(int(key));
            return;
         }
         refresh();
      }
   }
}
