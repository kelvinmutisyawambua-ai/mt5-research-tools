//+------------------------------------------------------------------+
//| OutcomeDump.mq5  TESTER ONLY. Never sends an order.           |
//| On real ticks it follows a PAPER sell and a PAPER buy opened at    |
//| every decision time of every day (same stop, break-even and time   |
//| exit as a typical intraday robot) and writes each result to a Common file.  |
//| One run = the real-tick outcome of every time-of-day idea at once. |
//+------------------------------------------------------------------+
#property strict
#property version "1.00"
input int    InpFirstMin  = 30;
input int    InpLastMin   = 1200;
input int    InpStepMin   = 5;
input double InpStopADR   = 0.15;
input double InpBEAfterR  = 1.0;
input double InpBELock    = 0.3;
input int    InpHoldA     = 120;
input int    InpHoldB     = 240;
input int    InpFlatMin   = 1110;
input int    InpADRDays   = 20;
input string InpFile      = "outcomes.csv";
struct VP { int dm; int side; double e; double sl; double S; bool be; datetime t0; double rA; bool doneA; };
VP       gP[];
int      gN = 0, gH = INVALID_HANDLE, gNext = 0;
datetime gDay = 0;
double   gAdr = 0;
bool     gSkip = false;
bool CalcADR(datetime ds,double &adr)
{  MqlRates r[]; int n=CopyRates(_Symbol,PERIOD_M15,ds-45*86400,ds-1,r); if(n<400) return false;
   double sum=0; int cnt=0; datetime cur=0; double hi=0,lo=0; int bars=0;
   for(int i=n-1;i>=0 && cnt<InpADRDays;i--)
   {  datetime d=r[i].time-(r[i].time%86400);
      if(d!=cur){ if(cur!=0 && bars>=60){ sum+=hi-lo; cnt++; } cur=d; hi=r[i].high; lo=r[i].low; bars=1; }
      else { if(r[i].high>hi) hi=r[i].high; if(r[i].low<lo) lo=r[i].low; bars++; } }
   if(cnt<InpADRDays && cur!=0 && bars>=60){ sum+=hi-lo; cnt++; }
   if(cnt<10) return false; adr=sum/cnt; return true; }
void CloseVP(int i,double px,string why)
{  double rB=gP[i].side*(px-gP[i].e)/gP[i].S; double rA=gP[i].doneA?gP[i].rA:rB;
   FileWriteString(gH,StringFormat("%s,%d,%d,%.3f,%.3f,%.4f,%.4f,%s\r\n",TimeToString(gP[i].t0,TIME_DATE),gP[i].dm,gP[i].side,gP[i].S,gP[i].e,rA,rB,why));
   gP[i]=gP[gN-1]; gN--; }
void AddVP(int dm,int side,double e,double S,datetime t0)
{  if(gN>=ArraySize(gP)) ArrayResize(gP,gN+256);
   gP[gN].dm=dm; gP[gN].side=side; gP[gN].e=e; gP[gN].sl=e-side*S; gP[gN].S=S; gP[gN].be=false; gP[gN].t0=t0; gP[gN].rA=0; gP[gN].doneA=false; gN++; }
int OnInit()
{  if(!MQLInfoInteger(MQL_TESTER)){ Print("OutcomeDump: tester only"); return INIT_FAILED; }
   gH=FileOpen(InpFile,FILE_WRITE|FILE_TXT|FILE_ANSI|FILE_COMMON); if(gH==INVALID_HANDLE) return INIT_FAILED;
   FileWriteString(gH,"day,dm,side,S,entry,rA,rB,why\r\n"); ArrayResize(gP,512); return INIT_SUCCEEDED; }
void OnTick()
{  datetime now=TimeCurrent(); datetime ds=now-(now%86400); int mins=(int)((now-ds)/60);
   double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID), ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK); if(bid<=0 || ask<=0) return;
   for(int i=gN-1;i>=0;i--)
   {  double pn=(gP[i].side>0)?bid:ask;
      if((gP[i].side<0 && ask>=gP[i].sl) || (gP[i].side>0 && bid<=gP[i].sl)){ CloseVP(i,gP[i].sl,gP[i].be?"be":"sl"); continue; }
      if(!gP[i].be && InpBEAfterR>0 && (pn-gP[i].e)*gP[i].side>=InpBEAfterR*gP[i].S){ gP[i].sl=gP[i].e+gP[i].side*InpBELock; gP[i].be=true; }
      if(!gP[i].doneA && now>=gP[i].t0+InpHoldA*60){ gP[i].rA=gP[i].side*(pn-gP[i].e)/gP[i].S; gP[i].doneA=true; }
      datetime d0=gP[i].t0-(gP[i].t0%86400);
      if(now>=gP[i].t0+InpHoldB*60 || (now-d0)/60>=InpFlatMin){ CloseVP(i,pn,"time"); continue; } }
   MqlDateTime w; TimeToStruct(now,w); if(w.day_of_week==0 || w.day_of_week==6) return;
   if(ds!=gDay){ gDay=ds; gAdr=0; gNext=InpFirstMin; gSkip=!CalcADR(ds,gAdr); }
   if(gSkip || gAdr<=0) return;
   while(gNext<=InpLastMin && mins>=gNext)
   {  if(mins<gNext+10){ double S=InpStopADR*gAdr; AddVP(gNext,-1,bid,S,now); AddVP(gNext,1,ask,S,now); }
      gNext+=InpStepMin; } }
void OnDeinit(const int reason)
{  double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID), ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);
   for(int i=gN-1;i>=0;i--) CloseVP(i,(gP[i].side>0)?bid:ask,"end");
   if(gH!=INVALID_HANDLE) FileClose(gH); }
