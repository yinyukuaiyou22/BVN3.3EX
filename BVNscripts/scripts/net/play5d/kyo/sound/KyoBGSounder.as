package net.play5d.kyo.sound
{
   import flash.media.*;
   import flash.net.*;
   import net.play5d.game.bvn.Debugger;
   
   public class KyoBGSounder
   {
      
      private static var _i:KyoBGSounder;
      
      public var sound:Object;
      
      public var playing:Boolean;
      
      private var _snd:Sound;
      
      private var _channel:SoundChannel;
      
      private var _soundTransform:SoundTransform = new SoundTransform();
      
      private var _channelPausePosition:int;
      
      public function KyoBGSounder()
      {
         super();
      }
      
      public static function get I() : KyoBGSounder
      {
         _i = _i || new KyoBGSounder();
         return _i;
      }
      
      public function get volume() : Number
      {
         return this._soundTransform.volume;
      }
      
      public function set volume(param1:Number) : void
      {
         this._soundTransform.volume = param1;
         if(Boolean(this._channel))
         {
            this._channel.soundTransform = this._soundTransform;
         }
      }
      
      public function play(param1:Object = null) : void
      {
         Debugger.log("bgm play");
         if(Boolean(this._snd))
         {
            return;
         }
         if(!param1)
         {
            param1 = this.sound;
         }
         if(Boolean(param1))
         {
            this.sound = param1;
            if(this.sound is String)
            {
               this._snd = new Sound(new URLRequest(this.sound as String));
            }
            if(this.sound is Class)
            {
               this._snd = new this.sound();
            }
            if(this.sound is Sound)
            {
               this._snd = this.sound as Sound;
            }
            this.playsnd();
            this.playing = true;
            return;
         }
         Debugger.log("没有可播放的音乐");
      }
      
      public function stop() : void
      {
         Debugger.log("bgm stop");
         if(Boolean(this._channel))
         {
            this._channel.stop();
            this._channel = null;
         }
         // 2026-10-30：不再调用 _snd.close()。
         // close() 的唯一语义是「中止仍在下载的流」，而本类的 BGM 全部是本地资源、由
         // new Sound(new URLRequest(...)) 完整加载后才 play(0, int.MAX_VALUE) 循环播放，
         // 不存在依赖"中止下载"的路径；流已关闭时再 close() 必抛 Error #2029
         // （close() 的前置条件就是流仍打开）—— 这正是每次切场景那串
         // "KyoBGSounder Error: #2029 … at flash.media::Sound/close()" 的来源。
         // 只丢弃引用即可：下次 play() 会重新 new 一个 Sound。
         this._snd = null;
         this.playing = false;
      }
      
      public function pause() : void
      {
         Debugger.log("bgm pause");
         if(Boolean(this._channel))
         {
            this._channelPausePosition = this._channel.position;
            this._channel.stop();
         }
      }
      
      public function resume() : void
      {
         Debugger.log("bgm resume");
         if(Boolean(this._channel))
         {
            this._channel = this._snd.play(this._channelPausePosition,int.MAX_VALUE,this._soundTransform);
         }
      }
      
      public function toogle() : void
      {
         if(this.playing)
         {
            this.stop();
         }
         else
         {
            this.play();
         }
      }
      
      private function playsnd() : void
      {
         this._channel = this._snd.play(0,int.MAX_VALUE,this._soundTransform);
      }
   }
}

