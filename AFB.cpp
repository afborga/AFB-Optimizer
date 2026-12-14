#define UNICODE
#define _UNICODE
#include <windows.h>
#include <tlhelp32.h>
#include <shellapi.h>
#include <commdlg.h>
#include <strsafe.h>
#include <stdio.h>
struct Profile {const char* id;const wchar_t* name;int heavy,mid,warn,crit;};
Profile profiles[]={{"ECO",L"ECO",1,2,65,80},{"NORMAL",L"NORMAL",3,4,75,85},{"DESARROLLO",L"DESARROLLO",3,5,80,90},{"EXCLUSIVO",L"EXCLUSIVO",1,1,85,92}};
const wchar_t *apps[]={L"chrome",L"brave",L"msedge",L"claude",L"ChatGPT",L"codex",L"Cursor",L"Code",L"blender",L"vmmemWSL",L"vlc",L"paintdotnet",L"filezilla",L"draw.io",L"Arduino IDE",L"GitHubDesktop",L"GoogleDriveFS",L"WindowsTerminal"};
constexpr int N=sizeof(apps)/sizeof(*apps);
struct Stats {bool active[N]; int heavy,mid,cpu,ram,freeMB; wchar_t names[512];};
Stats s={};int profile=1;
wchar_t config[MAX_PATH],detail[1024];
NOTIFYICONDATAW tray={};
HWND window;
UINT taskbar;
ULONGLONG highSince,lastAlert;
bool registered,busy;
int identify(const wchar_t* exe){
 wchar_t name[MAX_PATH];StringCchCopyW(name,MAX_PATH,exe);
 wchar_t* ext=wcsrchr(name,L'.');if(ext&&!lstrcmpiW(ext,L".exe"))*ext=0;
 for(int i=0;i<N;i++)if(!lstrcmpiW(name,apps[i]))return i;
 return -1;
}
void mark(Stats& x,int i){
 if(i<0||x.active[i])return;
 x.active[i]=true;
 if(x.names[0])StringCchCatW(x.names,512,L", ");
 StringCchCatW(x.names,512,apps[i]);
 if(i<10)x.heavy++;else x.mid++;
}
bool over(const Stats& x,const Profile& p,int i){
 int a=x.heavy,b=x.mid;
 if(i>=0&&!x.active[i]){if(i<10)a++;else b++;}
 return a>p.heavy||b>p.mid;
}
void readProfile(){
 char buf[32]={};FILE* f=_wfopen(config,L"rb");if(!f)return;
 fread(buf,1,31,f);fclose(f);buf[strcspn(buf,"\r\n")]=0;
 for(int i=0;i<4;i++)if(!lstrcmpiA(buf,profiles[i].id))profile=i;
}
bool save(int i){
 wchar_t tmp[MAX_PATH];if(FAILED(StringCchPrintfW(tmp,MAX_PATH,L"%s.tmp",config)))return false;
 FILE* f=_wfopen(tmp,L"wb");if(!f)return false;
 bool ok=fprintf(f,"%s\r\n",profiles[i].id)>0;
 return !fclose(f)&&ok&&MoveFileExW(tmp,config,MOVEFILE_REPLACE_EXISTING);
}
ULONGLONG ticks(FILETIME f){return (ULONGLONG(f.dwHighDateTime)<<32)|f.dwLowDateTime;}
bool sample(){
 readProfile();Stats x={};MEMORYSTATUSEX m={sizeof(m)};
 if(!GlobalMemoryStatusEx(&m))return false;
 x.ram=m.dwMemoryLoad;x.freeMB=int(m.ullAvailPhys>>20);
 static ULONGLONG prev,rest;
 FILETIME a,b,c;if(!GetSystemTimes(&a,&b,&c))return false;
 auto total=ticks(b)+ticks(c),idle=ticks(a);
 if(prev&&total>prev&&idle-rest<=total-prev)x.cpu=int(100*(total-prev-idle+rest)/(total-prev));
 else x.cpu=s.cpu;
 prev=total;rest=idle;
 HANDLE snap=CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS,0);
 if(snap==INVALID_HANDLE_VALUE)return false;
 PROCESSENTRY32W e={sizeof(e)};
 if(!Process32FirstW(snap,&e)){CloseHandle(snap);return false;}
 do{mark(x,identify(e.szExeFile));}while(Process32NextW(snap,&e));
 CloseHandle(snap);s=x;
 if(s.cpu<90)highSince=0;else if(!highSince)highSince=GetTickCount64();
 auto p=profiles[profile];
 StringCchPrintfW(detail,1024,L"%s     CPU %d%%     RAM %d%%     %d MiB libres\n\nPesadas %d/%d     Moderadas %d/%d\n%s",p.name,s.cpu,s.ram,s.freeMB,s.heavy,p.heavy,s.mid,p.mid,s.names);
 return true;
}
bool high(){return highSince&&GetTickCount64()-highSince>=20000;}
bool critical(){return s.ram>=profiles[profile].crit||s.freeMB<1024||high();}
HICON dots[4];
HICON dot(COLORREF color){
 BITMAPV5HEADER h={};h.bV5Size=sizeof(h);h.bV5Width=16;h.bV5Height=-16;h.bV5Planes=1;h.bV5BitCount=32;h.bV5Compression=BI_BITFIELDS;
 h.bV5RedMask=0xff0000;h.bV5GreenMask=0xff00;h.bV5BlueMask=0xff;h.bV5AlphaMask=0xff000000;
 DWORD *px=nullptr;HDC dc=GetDC(nullptr);
 HBITMAP bmp=CreateDIBSection(dc,(BITMAPINFO*)&h,DIB_RGB_COLORS,(void**)&px,nullptr,0);ReleaseDC(nullptr,dc);
 if(!bmp)return LoadIconW(NULL,IDI_INFORMATION);
 for(int i=0;i<256;i++){int x=i%16*2-15,y=i/16*2-15;px[i]=x*x+y*y<202?0xff000000|color:0;}
 ICONINFO info={TRUE,0,0,CreateBitmap(16,16,1,1,nullptr),bmp};
 HICON icon=CreateIconIndirect(&info);DeleteObject(info.hbmMask);DeleteObject(bmp);return icon;
}
void update(){
 if(!sample())return;
 auto p=profiles[profile];int level=critical()?3:over(s,p,-1)?2:s.ram>=p.warn?1:0;
 tray.uFlags=NIF_MESSAGE|NIF_ICON|NIF_TIP;tray.hIcon=dots[level];
 StringCchPrintfW(tray.szTip,128,L"AFB %s | CPU %d%% | RAM %d%% | Pesadas %d/%d | Moderadas %d/%d",p.name,s.cpu,s.ram,s.heavy,p.heavy,s.mid,p.mid);
 auto now=GetTickCount64();
 if(level&&(!lastAlert||now-lastAlert>=180000)){
  tray.uFlags|=NIF_INFO;tray.dwInfoFlags=NIIF_WARNING;
  StringCchCopyW(tray.szInfoTitle,64,L"AFB | Revisar consumo");
  StringCchCopyW(tray.szInfo,256,tray.szTip);lastAlert=now;
 }
 registered=Shell_NotifyIconW(registered?NIM_MODIFY:NIM_ADD,&tray)!=FALSE;
}
void launch(){
 wchar_t file[MAX_PATH]={};OPENFILENAMEW o={sizeof(o)};o.hwndOwner=window;o.lpstrFile=file;o.nMaxFile=MAX_PATH;
 o.lpstrFilter=L"Aplicaciones\0*.exe\0";o.lpstrTitle=L"AFB | Abrir programa";o.Flags=OFN_FILEMUSTEXIST|OFN_NOCHANGEDIR;
 if(!GetOpenFileNameW(&o))return;
 auto name=wcsrchr(file,L'\\');name=name?name+1:file;
 if(!sample()){MessageBoxW(window,L"No se pudo medir el consumo.",L"AFB",MB_ICONERROR);return;}
 if(over(s,profiles[profile],identify(name))||critical()||s.ram>=profiles[profile].warn){
  wchar_t msg[1600];StringCchPrintfW(msg,1600,L"%s\n\nSe supera un limite de consumo o de aplicaciones.\nAbrir %s igualmente?",detail,name);
  if(MessageBoxW(window,msg,L"AFB",MB_YESNO|MB_DEFBUTTON2|MB_ICONWARNING)!=IDYES)return;
 }
 if((INT_PTR)ShellExecuteW(window,L"open",file,nullptr,nullptr,SW_SHOWNORMAL)<=32)MessageBoxW(window,L"No se pudo abrir.",L"AFB",MB_ICONERROR);
}
void menu(){
 update();HMENU m=CreatePopupMenu();POINT pt;GetCursorPos(&pt);
 AppendMenuW(m,MF_GRAYED,0,tray.szTip);
 AppendMenuW(m,0,1,L"Abrir programa...");AppendMenuW(m,0,2,L"Ver consumo y aplicaciones");
 AppendMenuW(m,MF_SEPARATOR,0,nullptr);
 for(int i=0;i<4;i++){wchar_t label[100];auto p=profiles[i];StringCchPrintfW(label,100,L"%s  |  %d pesadas, %d moderadas",p.name,p.heavy,p.mid);AppendMenuW(m,i==profile?MF_CHECKED:0,10+i,label);}
 AppendMenuW(m,MF_SEPARATOR,0,nullptr);AppendMenuW(m,0,3,L"Salir de AFB");
 SetForegroundWindow(window);
 int id=TrackPopupMenu(m,TPM_RETURNCMD|TPM_RIGHTBUTTON,pt.x,pt.y,0,window,nullptr);DestroyMenu(m);
 if(id==1)launch();if(id==2)MessageBoxW(window,detail,L"AFB | Recursos",MB_OK);
 if(id==3)DestroyWindow(window);
 if(id>=10&&id<14){if(!save(id-10))MessageBoxW(window,L"No se pudo guardar el perfil.",L"AFB",MB_ICONERROR);update();}
}
LRESULT CALLBACK proc(HWND w,UINT msg,WPARAM wp,LPARAM lp){
 if(msg==WM_TIMER){update();return 0;}
 if(msg==taskbar&&taskbar){registered=false;update();return 0;}
 if(msg==WM_APP+1&&!busy&&(lp==WM_RBUTTONUP||lp==WM_LBUTTONUP)){busy=true;menu();busy=false;return 0;}
 if(msg==WM_DESTROY){Shell_NotifyIconW(NIM_DELETE,&tray);PostQuitMessage(0);return 0;}
 return DefWindowProcW(w,msg,wp,lp);
}
int WINAPI WinMain(HINSTANCE h,HINSTANCE,LPSTR arg,int){
 if(!GetModuleFileNameW(nullptr,config,MAX_PATH))return 1;
 auto slash=wcsrchr(config,L'\\');if(!slash)return 1;slash[1]=0;
 if(FAILED(StringCchCatW(config,MAX_PATH,L"perfil.txt")))return 1;
 if(!lstrcmpiA(arg,"--test")){
  Stats x={};const wchar_t* test[]={L"claude.exe",L"CLAUDE.EXE",L"codex.exe",L"vmmemWSL"};for(auto a:test)mark(x,identify(a));
  if(x.heavy!=3||over(x,profiles[1],identify(L"codex.exe"))||!over(x,profiles[1],identify(L"Code.exe")))return 2;
  if(!sample())return 3;
  return 0;
 }
 if(!lstrcmpiA(arg,"--open")){launch();return 0;}
 HANDLE mutex=CreateMutexW(nullptr,FALSE,L"Local\\AFBMonitor_v1");
 if(!mutex||GetLastError()==ERROR_ALREADY_EXISTS)return 0;
 WNDCLASSW wc={};wc.hInstance=h;wc.lpfnWndProc=proc;wc.lpszClassName=L"AFBMonitorV1";
 if(!RegisterClassW(&wc))return 4;
 window=CreateWindowW(wc.lpszClassName,L"AFB Recursos",0,0,0,0,0,nullptr,nullptr,h,nullptr);
 if(!window)return 5;
 taskbar=RegisterWindowMessageW(L"TaskbarCreated");
 dots[0]=dot(0x2ecc88);dots[1]=dot(0xffd043);dots[2]=dot(0xff9233);dots[3]=dot(0xff5050);
 tray.cbSize=sizeof(tray);tray.hWnd=window;tray.uID=1;tray.uCallbackMessage=WM_APP+1;
 update();if(!SetTimer(window,1,5000,nullptr))return 6;
 MSG m;while(GetMessageW(&m,nullptr,0,0)>0){TranslateMessage(&m);DispatchMessageW(&m);}
 CloseHandle(mutex);return 0;
}
