//+------------------------------------------------------------------+
//| BarDump.mq5  TESTER ONLY. Never trades.                    |
//| Writes each finished M5 bar of the tested symbol to a Common file |
//| so the research bench can read other markets' history.            |
//+------------------------------------------------------------------+
#property strict
#property version "1.00"
input string InpFile = "bars_m5.csv";
int      gH   = INVALID_HANDLE;
datetime gLast = 0;
int OnInit()
  {
   if(!MQLInfoInteger(MQL_TESTER)) { Print("BarDump: tester only"); return INIT_FAILED; }
   gH = FileOpen(InpFile, FILE_WRITE|FILE_TXT|FILE_ANSI|FILE_COMMON);
   if(gH == INVALID_HANDLE) return INIT_FAILED;
   FileWriteString(gH, "t,o,h,l,c\r\n");
   return INIT_SUCCEEDED;
  }
void OnTick()
  {
   datetime t0 = iTime(_Symbol, PERIOD_M5, 0);
   if(t0 == gLast) return;
   if(gLast != 0)
     {
      MqlRates r[];
      if(CopyRates(_Symbol, PERIOD_M5, 1, 1, r) == 1)
         FileWriteString(gH, StringFormat("%I64d,%s,%s,%s,%s\r\n", (long)r[0].time, DoubleToString(r[0].open,_Digits), DoubleToString(r[0].high,_Digits), DoubleToString(r[0].low,_Digits), DoubleToString(r[0].close,_Digits)));
     }
   gLast = t0;
  }
void OnDeinit(const int reason)
  {
   if(gH != INVALID_HANDLE) FileClose(gH);
  }
