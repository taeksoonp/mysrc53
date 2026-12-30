#
# sdb1 작업용 makefile
# https://stackoverflow.com/questions/17834582/run-make-in-each-subdirectory
#

Mytop = $(notdir $(shell pwd)) #make 실행경로임
Branch_name = $(shell python3 -c "print('$(Mytop)'.strip()[0:-1])")#기본 python gg7:2 gg8:3
Svn_cmd = up
Shares = console root/dist root/src/include edvr_hddvr_hisilicon_env.sh

#관심 폴더: 폴더는 진짜고 소스만 링크
Wgs = root/src/wgservice
#git worktree면 .git(파일)이 있다. svn이면 빈 값
Is_git := $(wildcard .git)
Git_upstream = origin/main
#링크로 바꿔치기하는 경로는 git이 디스크를 안 건드리게 한다(sparse-checkout). 안 그러면 merge를 거부한다
Sparse = '/*' $(patsubst %,'!/%',$(Shares)) '!/$(Wgs)/*.[ch]' '!/$(Wgs)/*.[ch]pp' '!/$(Wgs)/Makefile'

all: $(if $(Is_git),sparse)
	ln -sfn ../../$(Branch_name)/edvr_hddvr_hisilicon_env.sh .
	ln -sfn ../../$(Branch_name)/console .
	ln -sfn ../../../../$(Branch_name)/root/src/include root/src
	ln -sfn ../../dist root/
	$(link_wgs)

#없어진 소스의 끊어진 링크는 지우고 다시 건다
#mkdir: 소스가 전부 sparse로 빠지면 git이 빈 폴더까지 지운다
define link_wgs
	mkdir -p $(Wgs)
	find $(Wgs) -maxdepth 1 -xtype l -delete
	cd $(Wgs)/&&\
		ln -sf ../../../../../$(Branch_name)/$(Wgs)/*.[ch] .&&\
		ln -sf ../../../../../$(Branch_name)/$(Wgs)/*.[ch]pp .&&\
		ln -sf ../../../../../$(Branch_name)/$(Wgs)/Makefile .
endef

wgs:
	$(link_wgs)

#git 전용. 순서 중요: 링크를 치우고 -> sparse 설정 -> (all에서) 다시 링크
# expectFilesOutsideOfPatterns: 없으면 git이 링크 너머 파일을 보고 sparse를 스스로 푼다
# excludesFile: .git/info/exclude는 trunk랑 공용이라 못 쓴다. worktree 전용으로 만든다
sparse:
	@for f in $(Shares); do if [ -L $$f ]; then rm -v $$f; fi; done
	if [ -d $(Wgs) ]; then find $(Wgs) -maxdepth 1 -type l -delete; fi
	git sparse-checkout set --no-cone $(Sparse)
	git config --worktree sparse.expectFilesOutsideOfPatterns true
	d=`git rev-parse --absolute-git-dir` &&\
		{ cat ~/.config/git/ignore 2>/dev/null; echo; printf '/%s\n' $(Shares); } > $$d/exclude-links &&\
		git config --worktree core.excludesFile $$d/exclude-links

clean:
#귀찮다	@if [ -d console ]; then read -p "정말 지울거니?";
	-rm $(Shares) -r

ifneq ($(Is_git),)
#공유 소스는 $(Branch_name) 작업 폴더에서 오니까 거기서도 git pull 할 것
$(Svn_cmd):
	git fetch origin
	git merge $(Git_upstream)
	$(link_wgs)
else
$(Svn_cmd):
	svn $@
endif

tt:
	echo ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
	echo $(shell pwd)
	echo $(Mytop)
	@python -c "print len('$(Mytop)'), '$(Mytop)'.strip()[0:-1]"

.PHONY: all wgs sparse clean tt $(Svn_cmd)

#util
mkfile_path := $(abspath $(lastword $(MAKEFILE_LIST)))
current_dir := $(notdir $(patsubst %/,%,$(dir $(mkfile_path))))
lc = $(subst A,a,$(subst B,b,$(subst C,c,$(subst D,d,$(subst E,e,$(subst F,f,$(subst G,g,$(subst H,h,$(subst I,i,$(subst J,j,$(subst K,k,$(subst L,l,$(subst M,m,$(subst N,n,$(subst O,o,$(subst P,p,$(subst Q,q,$(subst R,r,$(subst S,s,$(subst T,t,$(subst U,u,$(subst V,v,$(subst W,w,$(subst X,x,$(subst Y,y,$(subst Z,z,$1))))))))))))))))))))))))))
