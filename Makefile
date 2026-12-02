# X-Groundwire Makefile
#
#   make dist            assemble dist-x/ (desk/ + the subdirectories of vendor/): the only tree
#                        that is ever committed to a ship.  Fails on anything Clay would drop.
#   make fix             regenerate desk/fix/*.txt from vectors/
#   make check-fix       fail if desk/fix/*.txt differ from vectors/
#   make verify-vendor   check every vendored file against vendor/PINS
#   make test            Python unit tests + the Hoon vectors under `urbit eval` (no ship needed)
#   make test-py         Python unit tests only
#   make test-eval       tools/evalcheck.py only
#   make test-ship       prints how to run the Hoon tests on a throwaway ship (tools/shiptest.py)
#   make clean           remove dist-x/ and Python caches

PY      ?= python3
DIST    := dist-x
SHELL   := /bin/sh
SHA256  := $(shell command -v sha256sum >/dev/null 2>&1 && echo sha256sum || echo "shasum -a 256")

# desk/fix/<name>.txt for every vectors/fixtures/<name>.json, plus vectors.txt
FIXTURES := $(notdir $(basename $(wildcard vectors/fixtures/*.json)))

.PHONY: dist fix check-fix verify-vendor test test-py test-eval test-ship selftest clean

dist: verify-vendor check-fix
	@rm -rf $(DIST)
	@mkdir -p $(DIST)
	@cp -R desk/. $(DIST)/
	@# the SUBDIRECTORIES of vendor/ only: vendor/PINS never reaches a ship
	@for d in vendor/*/; do \
	  ( cd "$$d" && find . -type f ! -name .DS_Store ) | while read -r f; do \
	    f="$${f#./}"; sub="$$(basename "$$d")"; \
	    if [ -e "$(DIST)/$$sub/$$f" ]; then \
	      echo "dist: $$sub/$$f exists in both desk/ and vendor/" >&2; exit 1; fi; \
	    mkdir -p "$(DIST)/$$sub/$$(dirname "$$f")"; \
	    cp "$$d$$f" "$(DIST)/$$sub/$$f"; \
	  done || { rm -rf $(DIST); exit 1; }; \
	done
	@find $(DIST) -name .DS_Store -delete
	@bad=0; \
	for f in $$(cd $(DIST) && find . -type f | sed 's|^\./||' | sort); do \
	  base="$$(basename "$$f")"; \
	  case "$$base" in \
	    .*)   echo "dist: hidden file $$f" >&2; bad=1; continue ;; \
	    *.*)  ;; \
	    *)    echo "dist: $$f has no extension (the runtime skips it without a word)" >&2; bad=1; continue ;; \
	  esac; \
	  case "$$base" in \
	    *.md|LICENSE*|desk.ship) echo "dist: $$f must not be inside the desk" >&2; bad=1; continue ;; \
	  esac; \
	  ext="$${base##*.}"; \
	  if [ ! -f "$(DIST)/mar/$$ext.hoon" ]; then \
	    echo "dist: $$f has mark %$$ext but there is no mar/$$ext.hoon (Clay drops the whole commit)" >&2; bad=1; \
	  fi; \
	  if [ ! -s "$(DIST)/$$f" ]; then echo "dist: $$f is empty" >&2; bad=1; fi; \
	done; \
	for f in sys.kelvin desk.bill desk.docket-0; do \
	  [ -f "$(DIST)/$$f" ] || { echo "dist: $$f is missing" >&2; bad=1; }; \
	done; \
	[ ! -e "$(DIST)/PINS" ] || { echo "dist: vendor/PINS was copied" >&2; bad=1; }; \
	[ "$$bad" = 0 ] || { echo "dist: FAILED, removing $(DIST)/" >&2; rm -rf $(DIST); exit 1; }
	@echo "dist: $(DIST)/ ready ($$(find $(DIST) -type f | wc -l | tr -d ' ') files)"

# Clay re-encodes .json, so the fixtures ride in the desk as one-line .txt files.
fix:
	@mkdir -p desk/fix
	@for n in $(FIXTURES); do cp "vectors/fixtures/$$n.json" "desk/fix/$$n.txt"; done
	@$(PY) -c 'import json,sys; sys.stdout.write(json.dumps(json.load(open("vectors/vectors.json", encoding="utf-8")), separators=(",", ":"), ensure_ascii=True))' > desk/fix/vectors.txt
	@echo "fix: wrote desk/fix/ ($(words $(FIXTURES)) fixtures + vectors.txt)"

check-fix:
	@[ -f vectors/vectors.json ] || { echo "check-fix: vectors/vectors.json is missing" >&2; exit 1; }
	@[ -n "$(FIXTURES)" ] || { echo "check-fix: no vectors/fixtures/*.json" >&2; exit 1; }
	@bad=0; \
	for n in $(FIXTURES); do \
	  cmp -s "vectors/fixtures/$$n.json" "desk/fix/$$n.txt" || { echo "check-fix: desk/fix/$$n.txt differs from vectors/fixtures/$$n.json (run: make fix)" >&2; bad=1; }; \
	  [ "$$(wc -l < "vectors/fixtures/$$n.json" | tr -d ' ')" = 0 ] || { echo "check-fix: vectors/fixtures/$$n.json is not a single line without a trailing newline" >&2; bad=1; }; \
	done; \
	for f in desk/fix/*.txt; do \
	  [ -e "$$f" ] || continue; \
	  n="$$(basename "$$f" .txt)"; \
	  [ "$$n" = vectors ] || [ -f "vectors/fixtures/$$n.json" ] || { echo "check-fix: $$f has no vectors/fixtures/$$n.json" >&2; bad=1; }; \
	done; \
	[ "$$bad" = 0 ]
	@$(PY) -c 'import json,sys; a=open("desk/fix/vectors.txt","rb").read(); b=json.load(open("vectors/vectors.json", encoding="utf-8")); e=("is not one line of ASCII" if (b"\n" in a or b"\r" in a or any(c>126 for c in a)) else ("differs from vectors/vectors.json" if json.loads(a)!=b else "")); sys.exit("check-fix: desk/fix/vectors.txt "+e+" (run: make fix)" if e else 0)'

verify-vendor:
	@bad=0; n=0; \
	while IFS="$$(printf '\t')" read -r path repo commit src sum; do \
	  case "$$path" in ''|'#'*) continue ;; esac; \
	  n=$$((n+1)); \
	  if [ ! -s "vendor/$$path" ]; then echo "verify-vendor: vendor/$$path is missing or empty" >&2; bad=1; continue; fi; \
	  got="$$($(SHA256) "vendor/$$path" | cut -d' ' -f1)"; \
	  [ "$$got" = "$$sum" ] || { echo "verify-vendor: vendor/$$path sha256 $$got, PINS says $$sum" >&2; bad=1; }; \
	done < vendor/PINS; \
	for f in $$(cd vendor && find . -type f ! -name PINS ! -name .DS_Store | sed 's|^\./||'); do \
	  grep -q "^$$f$$(printf '\t')" vendor/PINS || { echo "verify-vendor: vendor/$$f is not in vendor/PINS" >&2; bad=1; }; \
	done; \
	[ "$$bad" = 0 ] && echo "verify-vendor: $$n files match vendor/PINS"

test: test-py test-eval

test-py:
	PYTHONPATH=tools $(PY) -m unittest discover -s tests -t . -v

# Needs an `urbit` or `gw-vere` binary; tools/evalcheck.py says how it looks for one.
test-eval:
	$(PY) tools/evalcheck.py

selftest:
	./xgw selftest

test-ship:
	@echo "Hoon tests need a THROWAWAY ship on the Groundwire release kernel (never a shared ship):"
	@echo "  1. make dist"
	@echo "  2. python3 tools/shiptest.py --pier PIER commit          # desk %x; checks that the revision moved"
	@echo "  3. python3 tools/shiptest.py --pier PIER --session TMUX test"
	@echo "     (or in the dojo:  -test /=x=/tests ; count FAILED, CRASHED and '(build)' lines, not only OK)"
	@echo "docs/TESTING.md has a full run: boot, commit, tests, teeth, live checks."
	@echo "tests/kernel.hoon only builds on the Groundwire release kernel."

clean:
	@rm -rf $(DIST)
	@find . -name __pycache__ -prune -exec rm -rf {} + 2>/dev/null || true
