from pathlib import Path
import sys, os, plistlib, subprocess as sp
P=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(P))
from assets import compile_assets
bash='C:/Program Files/Git/bin/bash.exe' if os.name=='nt' else '/bin/bash'
install,remove=compile_assets()
plist=install.split("<<'PLIST_END'\n",1)[1].split('\nPLIST_END',1)[0]
data=plistlib.loads(plist.encode())
assert data['Label']=='app.lidline.power'
assert data['ProgramArguments'][:2]==['/bin/sh','-c']
script=data['ProgramArguments'][-1]
assert script==(P/'Power/monitor.sh').read_text()
for content in (install,remove,script):
    sp.run([bash,'-n'],input=content,text=True,check=True)
plistlib.loads((P/'App/Info.plist').read_bytes())
# Exercise the same loop on fake Mac power output with zero access to power settings.
mock=script.replace('/usr/bin/pmset','fakepower').replace('/usr/sbin/ioreg','fakelid').replace('/bin/sleep 3','step=$((step+1)); if [ "$step" -gt 7 ]; then break; fi')
mock="""step=0
current=0
fakepower(){
 if [ "$1 $2" = "-g batt" ]; then
   percent=73; source="AC Power"
   case $step in 2) source="Battery Power";; 3) percent=14;; 4) percent=100;; 5) return 1;; 6) percent=bad;; esac
   echo "Now drawing from '$source'"
   echo " -InternalBattery-0 (id=78901)   $percent%; charging"
 elif [ "$1" = -g ]; then echo " SleepDisabled $current"
 elif [ "$1" = -a ]; then current=$3; echo "step$step=$3"
 else echo "display off"
 fi
}
fakelid(){ if [ $step -lt 2 ];then echo '"AppleClamshellState" = Yes';else echo 'No';fi; }
"""+mock
out=sp.check_output([bash,'-c',mock],text=True).splitlines()
assert 'pmset' not in mock and 'ioreg' not in mock
assert out==['step0=1','display off','step2=0','step4=1','step5=0','step7=1','step8=0']
print('Pass: attach, lid display dark once, disconnect, low battery, recharge, unreadable or invalid power, shutdown')
