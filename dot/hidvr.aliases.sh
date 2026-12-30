#
# Util
#
alias showwhbs='env|egrep "(WHBS|CROSS|BUILD_BASE_DIR)"|sort'
#alias ccargs='find $Path -name \*.[hc] -or -name \*.cpp |xargs'
function findcc0()
{
	local Path=. Target=$1
	if [ $# -eq 0 ]; then
		echo "Usage: findcc [path] <pattern>"
		return
	elif [ $# -gt 1 ]; then
		Path=$1
		Target=$2
	fi

#https://share.google/aimode/TEPbHXT1XfZYN95YR
# -not -path 는 몽땅 읽고 결과만 숨긴댄다
# {} + : 파일마다 egrep을 띄우는 {} \; 보다 50배 빠르다
	find "$Path" \( -path './.venv' -o -type d -name project_linux -o -type d -name project_window \) -prune -o -type f \( -name \*.[hc] -o -name \*.[hc]pp -o -name \*.inc -o -name \*.rc -o -name \*.cs \) -exec egrep $Grep_args -e "$Target" {} +
}

function findcci()
{
	Grep_args=-nHi findcc0 "$@"
}

function findcc()
{
	Grep_args=-nH findcc0 "$@"
}

function findcc2()
{
	Grep_args='-nH -A1' findcc0 "$@"
}

function findui()
{
	local Path=. Target=$1
	if [ $# -eq 0 ]; then
		echo "Usage: findui [path] <pattern>"
		return
	elif [ $# -gt 1 ]; then
		Path=$1
		Target=$2
	fi

	find "$Path" -type f \( -name \*.qss -o -name \*.ini -o -name hd_factory.cpp -o -name \*.ui \) -exec egrep -nH "${@:3}" -e "$Target" {} +
}

function findjs()
{
	local Path=. Target=$1
	if [ $# -eq 0 ]; then
		echo "Usage: findjs [path] <pattern>"
		return
	elif [ $# -gt 1 ]; then
		Path=$1
		Target=$2
	fi

	find "$Path" -type f \( -name \*.js -o -name \*.html -o -name \*.ts \) ! -name \*.min.js -exec egrep -nH "${@:3}" -e "$Target" {} +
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
	local there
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
	*)
		echo "Usage: go libetc|libqt|tests|cotests|spotosd|util|webapp|rb1"
		return 1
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
alias rb1='config_prj $Rb1'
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
		Model_fullname=`model_id $2`
#저장부터 하면 오타 하나에 새 터미널까지 다 닫힌다
		check_model ~/prj/$1 "$Model_fullname" || return 1
		echo "Myprj=$1" > ~/prj/bin/myprj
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
# 빌드 폴더(worktree) 검사
#
	if [ "$Hiconf" = PC ]; then
		return
	elif [ -d "$Myprj_bld" ]; then
		echo "SOCID: $WHBS_BUILD_SOCID 임"
	else
		echo;echo;echo;echo;echo;echo;echo;echo;echo;echo
		echo "빌드 폴더 $Myprj_bld 없다?"
	fi
#
# external_library 링크
#
	if [[ -z "$WHBS_BUILD_SOCID" ]]; then
		echo "external_library link 만들어야 하는데 '$WHBS_BUILD_SOCID' 왜또 비냐?"
	elif [ "$Myprj" = trunk ]; then
		ln -sf ~/prj/wt/trunk$WHBS_BUILD_SOCID/root/src/external_library/dist ~/prj/trunk/root/src/external_library/
		ln -sf ~/prj/wt/trunk$WHBS_BUILD_SOCID/root/src/third_party/dist ~/prj/trunk/root/src/third_party/
	fi

	echo $ARCH $ARCH $ARCH $ARCH $ARCH $ARCH $ARCH $ARCH $ARCH $ARCH $ARCH
}

#
# env 스크립트는 모르는 모델이면 exit 1을 해서 터미널이 닫힌다. source 전에 검사한다
# $1 prj top, $2 model
#
function check_model()
{
	if [ ! -e "$1/edvr_hddvr_hisilicon_env.sh" ]; then
		echo "$1/edvr_hddvr_hisilicon_env.sh 없냐?"
		return 1
	elif ! grep -qF "\"\$model\" = \"$2\" ]" "$1/edvr_hddvr_hisilicon_env.sh"; then
		echo "$1 에 '$2' 모델 없다"
		return 1
	fi
}

# hi.conf 모델로 env 스크립트를 읽는다. $1 prj top
function load_env()
{
	Hiconf=`cat $HOME/etc/hi.conf`
	if [ "$Hiconf" = PC ];then
		echo pc linux임
		return
	fi
	check_model "$1" "$Hiconf" || return 1
	pushd "$1" || return 1
	. ./edvr_hddvr_hisilicon_env.sh $Hiconf `cat $HOME/etc/hi.ver`
	popd
}

#모델 환경
function sprjenv()
{
	hiprj_aliases
	load_env ~/prj/$Myprj #prj top에서

	#lazy var
	Myprj_bld=~/prj/wt/$Myprj$WHBS_BUILD_SOCID
}

#최상위 브렌치 빌드 환경. ttt명령에서 사용한다
function sbldenv()
{
	hiprj_aliases
	load_env "$Myprj_bld" && echo "^^^^^^^^^^^^^^^^^^^^^^^^^^ build 환경 설정 끝"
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
export CCC64=yes #종철때문에 수동 1개
source ~/prj/bin/myprj

sprjenv	#set my project env.

echo ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
echo $ARCH $ARCH $ARCH $ARCH $ARCH $ARCH $ARCH $ARCH $ARCH $ARCH $ARCH
