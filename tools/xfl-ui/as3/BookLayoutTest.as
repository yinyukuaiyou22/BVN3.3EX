package
{
   import flash.desktop.NativeApplication;
   import flash.display.Sprite;
   import net.play5d.game.bvn.data.*;

   public class BookLayoutTest extends Sprite
   {
      public function BookLayoutTest()
      {
         var cfg:SelectStageConfigVO = new SelectStageConfigVO();
         var xml:XML = <select_config><char_list>
            <page><left><item>A<plugin id="a1"/></item></left>
            <right><row><item>B</item><item/><item>C</item></row><row><item>D</item></row></right></page>
            <page><right><item>E</item></right></page>
         </char_list><assist_list><page><left><item>F</item></left></page></assist_list></select_config>;
         cfg.setByXML(xml);
         cfg.charList.list.push(new SelectCharListItemVO(7,12,"extra"));
         var view:SelectCharListConfigVO = cfg.charList.bookLayout();
         check(view.list.length == 6 && view.list[0].pluginIDs[0] == "a1");
         cell(view,0,0,0);
         cell(view,1,4,0);
         cell(view,2,6,0);
         cell(view,3,4,1);
         cell(view,4,4,4);
         cell(view,5,0,8);
         cell(cfg.assistList.bookLayout(),0,0,0);
         var invalid:XML = <select_config><char_list><page><left/></page></char_list></select_config>;
         for(var i:int=0;i<17;i++) invalid.char_list.page.left[0].appendChild(<item>X</item>);
         var rejected:Boolean = false;
         try { cfg.setByXML(invalid); } catch(e:ArgumentError) { rejected = true; }
         check(rejected && cfg.charList.list.length == 7);
         xml = <select_config><char_list><row offset="435,0"><item/></row></char_list></select_config>;
         for(i=1;i<=257;i++) xml.char_list.row[0].appendChild(<item offset="-140,0">{i}</item>);
         cfg.setByXML(xml);
         view = cfg.charList.bookLayout();
         check(view.list.length == 257 && cfg.charList.list[1].offset.x == 295);
         for(i=0;i<4;i++)
         {
            cell(view,3+i*4,3,i);
            cell(view,16+i*4,4,i);
         }
         cell(view,31,7,3);
         cell(view,32,0,4);
         cell(view,256,0,32);
         trace("BOOK_LAYOUT_PASS");
         NativeApplication.nativeApplication.exit();
      }

      private function cell(view:SelectCharListConfigVO, index:int, x:int, y:int) : void
      {
         var item:SelectCharListItemVO = view.list[index];
         check(item.x == x && item.y == y);
      }

      private function check(ok:Boolean) : void
      {
         if(!ok) throw new Error("Book layout assertion failed");
      }
   }
}
