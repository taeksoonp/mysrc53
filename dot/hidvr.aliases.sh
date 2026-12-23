#
# Util
#
alias showwhbs='env|egrep "(WHBS|CROSS|BUILD_BASE_DIR)"|sort'
#alias ccargs='find $Path -name \*.[hc] -or -name \*.cpp |xargs'
function findcc0()
{
	if [ $# -eq 0 ]; then
		echo "Usage: findcc [path] <pattern>"
		echo "Tip: If you want space in pattern, you can do it like this 'findcc abc\sxyz'"
		return
	elif [ $# -gt 1 ]; then
		Path=$1
		Target=$2
	else
		Path=.
		Target=$1
	fi

#https://share.google/aimode/TEPbHXT1XfZYN95YR
# -not -path 는 몽땅 읽고 결과만 숨긴댄다
	find $Path \( -path './.venv' -o -type d -name project_linux -o -type d -name project_window \) -prune -o -type f \( -name \*.[hc] -o -name \*.[hc]pp -o -name \*.inc -o -name \*.rc -o -name \*.cs \) -exec egrep $Grep_args $Target {} \;
}

function findcci()
{
	Grep_args=-nHi findcc0 $*
}

function findcc()
{
	Grep_args=-nH findcc0 $*
}

function findcc2()
{
	Grep_args=-nH -A1 findcc0 $*
}

function findui()
{
	if [ $# -eq 0 ]; then
		echo "Usage: findui [path] <pattern>"
		return
	elif [ $# -gt 1 ]; then
		Path=$1
		Target=$2
	else
		Path=.
		Target=$1
	fi

	find $Path -type f -name \*.qss -or -name \*.ini -or -name hd_factory.cpp -or -name \*.ui |xargs egrep -n $Target $3 $4 $5
}

function findjs()
{
	if [ $# -eq 0 ]; then
		echo "Usage: findjs [path] <pattern>"
		return
	elif [ $# -gt 1 ]; then
		Path=$1
		Target=$2
	else
		Path=.
		Target=$1
	fi

#ng-_-;  find $Path -type f -not -path "*/project_linux/*" -name \*.[hc] -or -name \*.cpp |xargs egrep -n $Target $3 $4 $5
	find $Path -type f -name \*.js -or -name \*.html -or -name \*.ts |grep -v .min.js|xargs egrep -n $Target $3 $4 $5
}

#
# pts prj 환경: 매번
#
function hiprj_aliases()
{
	Console_top=~/prj/$Myprj/console
	Console_src=$Console_top/src
	Rb1=RB-10.8.300
	Rb2=RB-10.8.200
	Rbs1=RB-SONE-1.1.2

#-_-;
	Vmcrb=VMC-RB-2.2.0

	if [ "$Myprj" = wrns ]; then
		Consrc1=~/prj/$Myprj/wrs2
	else
		Consrc1=$Console_top/src/console
	fi
	Myprj_top=~/prj/$Myprj

	#aliases들은 lazy 변수임
	alias tt='cd $Console_top'
	alias s='cd $Console_top/src'
	alias c='cd $Consrc1'

	alias ts='cd $Consrc1/project_linux/ts'
	alias u='cd $Consrc1/ui/v5'
	alias uu='cd $Consrc1/ui/s1'
	alias bb='cd $Consrc1/project_linux'
	alias ccc='cd $Consrc1/project_linux/${WHBS_CONSOLE_TARGETID}'
	alias bbb='cd $Consrc1/project_window/'
	alias cccc='cd $Consrc1/project_window/${WHBS_CONSOLE_TARGETID}'

	alias ttt='cd $Myprj_bld;sbldenv'
	alias t='cd $Myprj_top'
	alias r='cd $Myprj_bld/root'
	alias k='cd $Myprj_bld/linux'
	alias sss='cd $Myprj_bld/root/src'
	alias sss1='cd $Myprj_bld/root/src/s1service'
	alias sssp='cd $Myprj_bld/root/src/p2p'
	alias sssw='cd $Myprj_bld/root/src/wgservice'
	alias sssnvr='cd $Myprj_bld/root/src/nvr_library'
	alias sssex='cd $Myprj_bld/root/src/external_library'
	alias sss3rd='cd $Myprj_bld/root/src/third_party'
	alias sssn='cd $Myprj_bld/root/src/edvrcore_v7'
	alias n='cd $Myprj_bld/root/src/edvrcore_v7'
	alias b='cd $Myprj_bld/root/build'
	alias dist='cd $Myprj_bld/root/dist'
	alias base2='cd $Myprj_bld/root/base2'
}

function go()
{
	case $1 in
	libetc)
		there=$Console_top/lib/etc
		;;
	libqt)
		there=$Console_top/lib/qt4
		;;
	tests)
		there=$Console_src/tests
		;;
	cotests)
		there=$Console_src/cotests
		;;
	spotosd)
		there=$Console_src/spotosd
		;;
	util)
		there=$Console_src/util
		;;
	webapp)
		there=$Myprj_bld/root/src/webapp
		;;
	rb1)
		there=~/prj/$Rb1/console/src/console
		;;
	esac

	cd $there
}

# Model ID 찾기
function model_id() {
# '-' 넣기
# dvr: 숫자f-알파벳, nvr: 숫자p-알파벳
# 200427 dvr, nvr 1개(uhn1600-h2-v2) 임시?
	sed '
#ex) shn808ph2v3: P-H2-V3, uhd1608fuv3: F-U-V3
		s/\([0-9]\)\([fp]\)\([a-z]\)/\1\2-\3/
		s/\(-h[0-9]\)\([a-z]\)/\1-\2/
		s/\(-u\)\([a-z]\)/\1-\2/
#v2들, 2번째는 노예들 ex) uhn1600h2v2
		s/h\([0-9]\)v\([0-9]\)/h\1-v\2/
		s/urv2/ur-v2/
#v3r2
		s/v\([0-9]\)r\([0-9]\)/v\1-r\2/

#UHN6400-H6R-V3 @261203
		s/\([0-9]\)h\([0-9]\)rv/\1-h\2r-v/
#UHN6400-H6R, -H8 @261203
		s/\([0-9]\)h\([0-9]\)/\1-h\2/

#대문자로 변환
		s/\(.*\)/\U\1/
		' <<< $1
}

#
# prj 변환 alias
#
alias wprj='config_prj wrns'
alias hprj='config_prj trunk'
alias rb0='config_prj $Rb0'
alias rb1='config_prj $Rb1'
alias rbs0='config_prj $Rbs0'
alias rbs1='config_prj $Rbs1'
alias vmcrb='config_prj $Vmcrb'

#
# prj. 환경 설정
#
# 190515 $1 Mycon 퇴출
# $1 Myprj, $2 model-id
#
function config_prj() {
	if [ "$2" ]; then
		echo "Myprj=$1" > ~/prj/bin/myprj
		Model_fullname=`model_id $2`
		echo ${Model_fullname} > $HOME/etc/hi.conf
		echo "이렇게 한다: $1 $2 ${Model_fullname}"

	elif [ "$1" = wrns ]; then
		echo "Myprj=wrns" > ~/prj/bin/myprj
		echo PC > $HOME/etc/hi.conf

	else
		echo "what model? 어떤거?"
		echo currently, $Myprj, `cat $HOME/etc/hi.conf`
		return
	fi
	source ~/prj/bin/myprj
	sprjenv

#
# soc id(알파벳 한 자) 검사
#
	if [ "$WHBS_BUILD_SOCID" = "${Myprj_bld: -1}" ]; then
		echo "SOCID: $WHBS_BUILD_SOCID 임"
	else
		echo;echo;echo;echo;echo;echo;echo;echo;echo;echo
		echo "$Myprj_top 하고 socid-$WHBS_BUILD_SOCID 하고 안 맞는다?"
	fi
#
# external_library 링크
#
	if [[ -z "$WHBS_BUILD_SOCID" ]]; then
		echo "external_library link 만들어야 하는데 '$WHBS_BUILD_SOCID' 왜또 비냐?"
	elif [ "$Myprj" = trunk ]; then
		ln -sf ~/prj/dvrtop/trunk$WHBS_BUILD_SOCID/root/src/external_library/dist ~/prj/trunk/root/src/external_library/
		ln -sf ~/prj/dvrtop/trunk$WHBS_BUILD_SOCID/root/src/third_party/dist ~/prj/trunk/root/src/third_party/
	fi

	echo $ARCH $ARCH $ARCH $ARCH $ARCH $ARCH $ARCH $ARCH $ARCH $ARCH $ARCH
}

#모델 환경
function sprjenv()
{
	hiprj_aliases
	if [ "$Hiconf" = PC ];then
		echo pc linux임
	else
		pushd .
		cd ~/prj/$Myprj #prj top에서
		. edvr_hddvr_hisilicon_env.sh `cat $HOME/etc/hi.conf $HOME/etc/hi.ver`
		popd
	fi

	#lazy var
	Myprj_bld=~/prj/dvrtop/$Myprj$WHBS_BUILD_SOCID
}

#최상위 브렌치 빌드 환경. ttt명령에서 사용한다
function sbldenv()
{
	hiprj_aliases
	Hiconf=`cat $HOME/etc/hi.conf`
	if [ "$Hiconf" = PC ];then
		echo pc linux임
	else
		pushd .
		cd $Myprj_bld &&. ./edvr_hddvr_hisilicon_env.sh `cat $HOME/etc/hi.conf $HOME/etc/hi.ver` ||  echo $Myprj_bld 없냐?
		echo "^^^^^^^^^^^^^^^^^^^^^^^^^^ build 환경 설정 끝"
		popd
	fi
}

#
# util2: gcc toolset
#
host2gts() {
	sed 's/-ca\([0-9]\)-/-ca\1gts-/' <<<$CROSS_HOST
}

#
# pts prj 환경: main
#
export ARCH=arm #default arm
source ~/prj/bin/myprj
sprjenv	#set my project env.
export CCC64=yes #종철때문에 수동 1개
#필요하냐? sync_third_party_files

echo ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
echo $ARCH $ARCH $ARCH $ARCH $ARCH $ARCH $ARCH $ARCH $ARCH $ARCH $ARCH
