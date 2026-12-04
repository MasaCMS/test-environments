.PHONY: help start stop down clean \
	mysql mariadb postgres mssql \
	lucee-mysql lucee-mariadb lucee-postgres lucee-mssql \
	boxlang-mysql boxlang-mariadb boxlang-postgres boxlang-mssql \
	adobe-mysql adobe-mariadb adobe-postgres adobe-mssql adobe-clear-cfclasses \
	start-env start-e2e e2e e2e-all e2e-features e2e-report

# Lucee image tag (latest, 8.0, ...), read by lucee/*/docker-compose.yml
LUCEE_VERSION ?= latest
export LUCEE_VERSION

# Colors for output
RED := \033[0;31m
GREEN := \033[0;32m
YELLOW := \033[1;33m
BLUE := \033[0;34m
CYAN := \033[0;36m
NC := \033[0m # No Color

# Default target - interactive menu
.DEFAULT_GOAL := start

help: ## Show this help message
	@echo "$(CYAN)MasaCMS Test Environment Manager$(NC)"
	@echo ""
	@echo "$(GREEN)Available commands:$(NC)"
	@echo "  make start          - Interactive menu: start an environment or run E2E tests"
	@echo "  make stop           - Stop all running containers"
	@echo "  make down           - Stop and remove all containers"
	@echo "  make clean          - Remove all containers and volumes"
	@echo ""
	@echo "$(GREEN)Database-only targets:$(NC)"
	@echo "  make mysql          - Start MySQL database only"
	@echo "  make mariadb        - Start MariaDB database only"
	@echo "  make postgres       - Start PostgreSQL database only"
	@echo "  make mssql          - Start MSSQL database only"
	@echo ""
	@echo "$(GREEN)Combined targets (DB + CF Engine):$(NC)"
	@echo "  make lucee-mysql    - Start MySQL + Lucee"
	@echo "  make lucee-mariadb  - Start MariaDB + Lucee"
	@echo "  make lucee-postgres - Start PostgreSQL + Lucee"
	@echo "  make lucee-mssql    - Start MSSQL + Lucee"
	@echo ""
	@echo "  make boxlang-mysql    - Start MySQL + BoxLang"
	@echo "  make boxlang-mariadb  - Start MariaDB + BoxLang"
	@echo "  make boxlang-postgres - Start PostgreSQL + BoxLang"
	@echo "  make boxlang-mssql    - Start MSSQL + BoxLang"
	@echo ""
	@echo "  make adobe-mysql    - Start MySQL + Adobe ColdFusion (default: cf23)"
	@echo "  make adobe-mariadb  - Start MariaDB + Adobe ColdFusion (default: cf23)"
	@echo "  make adobe-postgres - Start PostgreSQL + Adobe ColdFusion (default: cf23)"
	@echo "  make adobe-mssql    - Start MSSQL + Adobe ColdFusion (default: cf23)"
	@echo ""
	@echo "$(GREEN)E2E smoke tests (Playwright, fresh isolated environment per run):$(NC)"
	@echo "  make e2e ENGINE=lucee DB=mysql  - Run smoke tests on one combination"
	@echo "  make e2e-all                    - One DB per engine (FULL=1 for all 12)"
	@echo "  make e2e-features ENGINE=.. DB=..- Run the Gherkin features only"
	@echo "  Options (all targets; comma separated lists allowed):"
	@echo "    ENGINE=lucee,boxlang DB=mysql,postgres  - specific engine/DB combinations"
	@echo "    FULL=1                                  - all engines x all DBs (e2e-all)"
	@echo "    FEATURE=forms,security                  - specific feature folders (default: all)"
	@echo "    TAG='@admin'                            - only scenarios with this tag"
	@echo "    PROJECT=smoke,features                  - which test projects to run"
	@echo "    LUCEE_VERSION=6.2|7.1|8.0|latest        - Lucee version (default: latest)"
	@echo "    BROWSER=chromium|firefox|webkit         - browser engine (default: chromium)"
	@echo "    HEADED=1                                - show the browser window (default: headless)"
	@echo "    SLOWMO=500                              - ms pause before each browser action, human speed (default: 500; 0 = full speed)"
	@echo "    SHOW_REPORT=1                           - open the HTML report in the browser when done"
	@echo "    Example: make e2e ENGINE=lucee DB=mysql,postgres FEATURE=forms"
	@echo "  make e2e-report                 - Open the last HTML report"
	@echo ""
	@echo "$(GREEN)Adobe ColdFusion version selection:$(NC)"
	@echo "  CF_VERSION=cf21     - ColdFusion 2021"
	@echo "  CF_VERSION=cf23     - ColdFusion 2023 (default)"
	@echo "  CF_VERSION=cf25     - ColdFusion 2025"
	@echo "  CF_VERSION=latest   - Latest version"
	@echo "  Example: make adobe-mysql CF_VERSION=cf25"
	@echo ""
	@echo "$(GREEN)Lucee version selection:$(NC)"
	@echo "  LUCEE_VERSION=6.2    - Lucee 6.2"
	@echo "  LUCEE_VERSION=7.1    - Lucee 7.1"
	@echo "  LUCEE_VERSION=8.0    - Lucee 8.0"
	@echo "  LUCEE_VERSION=latest - Latest version (default)"
	@echo "  Example: make lucee-mysql LUCEE_VERSION=8.0"

# Interactive start menu: start an environment or run the E2E tests
start:
	@echo "$(CYAN)╔════════════════════════════════════════╗$(NC)"
	@echo "$(CYAN)║  MasaCMS Test Environment Manager      ║$(NC)"
	@echo "$(CYAN)╚════════════════════════════════════════╝$(NC)"
	@echo ""
	@echo "$(GREEN)What do you want to do?$(NC)"
	@echo "  1) Start a DB + CF engine environment"
	@echo "  2) Run E2E tests"
	@echo ""
	@read -p "Enter choice (1-2): " mode; \
	case $$mode in \
		1) $(MAKE) --no-print-directory start-env ;; \
		2) $(MAKE) --no-print-directory start-e2e ;; \
		*) echo "$(RED)Invalid choice$(NC)"; exit 1 ;; \
	esac

# Interactive E2E selection: engines, databases and features
start-e2e:
	@echo ""; \
	echo "$(GREEN)Select ColdFusion Engine:$(NC)"; \
	echo "  1) Lucee"; echo "  2) BoxLang"; echo "  3) Adobe ColdFusion"; echo "  4) All engines"; echo ""; \
	read -p "Enter engine choice (1-4): " ec; \
	case $$ec in 1) E="lucee" ;; 2) E="boxlang" ;; 3) E="adobe" ;; 4) E="" ;; *) echo "$(RED)Invalid choice$(NC)"; exit 1 ;; esac; \
	LV=""; \
	if [ "$$E" = "lucee" ] || [ -z "$$E" ]; then \
		echo ""; \
		echo "$(GREEN)Select Lucee Version:$(NC)"; \
		echo "  1) Lucee 6.2"; echo "  2) Lucee 7.1"; echo "  3) Lucee 8.0"; echo "  4) Latest"; echo ""; \
		read -p "Enter version choice (1-4): " lc; \
		case $$lc in 1) LV="6.2" ;; 2) LV="7.1" ;; 3) LV="8.0" ;; 4) LV="latest" ;; *) echo "$(RED)Invalid choice$(NC)"; exit 1 ;; esac; \
	fi; \
	echo ""; \
	echo "$(GREEN)Select Database:$(NC)"; \
	echo "  1) MySQL"; echo "  2) MariaDB"; echo "  3) PostgreSQL"; echo "  4) MSSQL"; \
	echo "  5) One per engine (reduced matrix)"; echo "  6) All databases"; echo ""; \
	read -p "Enter database choice (1-6): " dc; \
	F=""; \
	case $$dc in 1) D="mysql" ;; 2) D="mariadb" ;; 3) D="postgres" ;; 4) D="mssql" ;; 5) D="" ;; 6) D=""; F=1 ;; *) echo "$(RED)Invalid choice$(NC)"; exit 1 ;; esac; \
	echo ""; \
	echo "$(GREEN)Select tests:$(NC)"; \
	echo "  1) Smoke tests only"; echo "  2) All features"; echo "  3) Specific features"; echo "  4) Smoke tests + all features"; echo ""; \
	read -p "Enter test choice (1-4): " tc; \
	P=""; FE=""; \
	case $$tc in \
		1) P="smoke" ;; \
		2) P="features"; FE="all" ;; \
		3) echo ""; echo "Available features:"; \
		   for d in e2e-tests/features/*/; do n=$$(basename $$d); case $$n in steps|support) ;; *) echo "  $$n" ;; esac; done; \
		   echo "  startup"; echo ""; \
		   read -p "Features (comma separated): " FE; \
		   [ -n "$$FE" ] || { echo "$(RED)No feature given$(NC)"; exit 1; } ;; \
		4) P="smoke,features"; FE="all" ;; \
		*) echo "$(RED)Invalid choice$(NC)"; exit 1 ;; \
	esac; \
	echo ""; \
	echo "$(GREEN)Select browser:$(NC)"; \
	echo "  1) Chromium"; echo "  2) Firefox"; echo "  3) WebKit"; echo ""; \
	read -p "Enter browser choice (1-3): " bc; \
	case $$bc in 1) B="chromium" ;; 2) B="firefox" ;; 3) B="webkit" ;; *) echo "$(RED)Invalid choice$(NC)"; exit 1 ;; esac; \
	echo ""; \
	read -p "Show the browser window (headed)? [y/N]: " hc; \
	case $$hc in y|Y) H=1 ;; *) H="" ;; esac; \
	read -p "Open the HTML report in the browser when done? [y/N]: " rc; \
	case $$rc in y|Y) R=1 ;; *) R="" ;; esac; \
	echo ""; \
	echo "$(YELLOW)Running E2E: engine=$${E:-all} db=$${D:-default} features=$${FE:-none} browser=$$B headed=$${H:-no}$${LV:+ lucee=$$LV}$(NC)"; \
	$(MAKE) --no-print-directory e2e-all $${LV:+LUCEE_VERSION=$$LV} ENGINE=$$E DB=$$D FULL=$$F PROJECT=$$P FEATURE=$$FE BROWSER=$$B HEADED=$$H SHOW_REPORT=$$R

# Interactive environment start menu
start-env:
	@echo "$(CYAN)╔════════════════════════════════════════╗$(NC)"
	@echo "$(CYAN)║  MasaCMS Test Environment Setup        ║$(NC)"
	@echo "$(CYAN)╔════════════════════════════════════════╗$(NC)"
	@echo ""
	@echo "$(GREEN)Select Database:$(NC)"
	@echo "  1) MySQL"
	@echo "  2) MariaDB"
	@echo "  3) PostgreSQL"
	@echo "  4) MSSQL"
	@echo ""
	@read -p "Enter database choice (1-4): " db_choice; \
	case $$db_choice in \
		1) DB="mysql" ;; \
		2) DB="mariadb" ;; \
		3) DB="postgres" ;; \
		4) DB="mssql" ;; \
		*) echo "$(RED)Invalid choice$(NC)"; exit 1 ;; \
	esac; \
	echo ""; \
	echo "$(GREEN)Select ColdFusion Engine:$(NC)"; \
	echo "  1) Lucee"; \
	echo "  2) BoxLang"; \
	echo "  3) Adobe ColdFusion"; \
	echo ""; \
	read -p "Enter engine choice (1-3): " engine_choice; \
	case $$engine_choice in \
		1) ENGINE="lucee"; \
		   echo ""; \
		   echo "$(GREEN)Select Lucee Version:$(NC)"; \
		   echo "  1) Lucee 6.2"; \
		   echo "  2) Lucee 7.1"; \
		   echo "  3) Lucee 8.0"; \
		   echo "  4) Latest"; \
		   echo ""; \
		   read -p "Enter version choice (1-4): " version_choice; \
		   case $$version_choice in \
		       1) LUCEE_VERSION="6.2" ;; \
		       2) LUCEE_VERSION="7.1" ;; \
		       3) LUCEE_VERSION="8.0" ;; \
		       4) LUCEE_VERSION="latest" ;; \
		       *) echo "$(RED)Invalid choice$(NC)"; exit 1 ;; \
		   esac ;; \
		2) ENGINE="boxlang" ;; \
		3) ENGINE="adobe"; \
		   echo ""; \
		   echo "$(GREEN)Select Adobe ColdFusion Version:$(NC)"; \
		   echo "  1) ColdFusion 2021"; \
		   echo "  2) ColdFusion 2023"; \
		   echo "  3) ColdFusion 2025"; \
		   echo "  4) Latest"; \
		   echo ""; \
		   read -p "Enter version choice (1-4): " version_choice; \
		   case $$version_choice in \
		       1) CF_VERSION="cf21" ;; \
		       2) CF_VERSION="cf23" ;; \
		       3) CF_VERSION="cf25" ;; \
		       4) CF_VERSION="latest" ;; \
		       *) echo "$(RED)Invalid choice$(NC)"; exit 1 ;; \
		   esac ;; \
		*) echo "$(RED)Invalid choice$(NC)"; exit 1 ;; \
	esac; \
	echo ""; \
	if [ "$$ENGINE" = "adobe" ]; then \
		echo "$(YELLOW)Starting $$DB database and Adobe ColdFusion $$CF_VERSION...$(NC)"; \
		$(MAKE) $$ENGINE-$$DB CF_VERSION=$$CF_VERSION; \
	elif [ "$$ENGINE" = "lucee" ]; then \
		echo "$(YELLOW)Starting $$DB database and Lucee $$LUCEE_VERSION...$(NC)"; \
		$(MAKE) $$ENGINE-$$DB LUCEE_VERSION=$$LUCEE_VERSION; \
	else \
		echo "$(YELLOW)Starting $$DB database and $$ENGINE engine...$(NC)"; \
		$(MAKE) $$ENGINE-$$DB; \
	fi

# Database-only targets
mysql:
	@echo "$(YELLOW)Starting MySQL database...$(NC)"
	@cd mysql && docker compose up -d
	@echo "$(GREEN)✓ MySQL is running on port 3306$(NC)"

mariadb:
	@echo "$(YELLOW)Starting MariaDB database...$(NC)"
	@cd mariadb && docker compose up -d
	@echo "$(GREEN)✓ MariaDB is running on port 3307$(NC)"

postgres:
	@echo "$(YELLOW)Starting PostgreSQL database...$(NC)"
	@cd postgres && docker compose up -d
	@echo "$(GREEN)✓ PostgreSQL is running on port 5432$(NC)"

mssql:
	@echo "$(YELLOW)Starting MSSQL database...$(NC)"
	@cd mssql && docker compose up -d
	@echo "$(GREEN)✓ MSSQL is running on port 1434$(NC)"

# Lucee targets
lucee-mysql: mysql
	@echo "$(YELLOW)Starting Lucee with MySQL...$(NC)"
	@cd lucee/mysql && docker compose up -d
	@echo "$(GREEN)✓ Lucee is running on http://localhost:18181$(NC)"

lucee-mariadb: mariadb
	@echo "$(YELLOW)Starting Lucee with MariaDB...$(NC)"
	@cd lucee/mariadb && docker compose up -d
	@echo "$(GREEN)✓ Lucee is running on http://localhost:18180$(NC)"

lucee-postgres: postgres
	@echo "$(YELLOW)Starting Lucee with PostgreSQL...$(NC)"
	@cd lucee/postgres && docker compose up -d
	@echo "$(GREEN)✓ Lucee is running on http://localhost:18182$(NC)"

lucee-mssql: mssql
	@echo "$(YELLOW)Starting Lucee with MSSQL...$(NC)"
	@cd lucee/mssql && docker compose up -d
	@echo "$(GREEN)✓ Lucee is running on http://localhost:18183$(NC)"

# BoxLang targets
boxlang-mysql: mysql
	@echo "$(YELLOW)Starting BoxLang with MySQL...$(NC)"
	@cd boxlang/mysql && docker compose up -d
	@echo "$(GREEN)✓ BoxLang is running on http://localhost:18281$(NC)"

boxlang-mariadb: mariadb
	@echo "$(YELLOW)Starting BoxLang with MariaDB...$(NC)"
	@cd boxlang/mariadb && docker compose up -d
	@echo "$(GREEN)✓ BoxLang is running on http://localhost:18280$(NC)"

boxlang-postgres: postgres
	@echo "$(YELLOW)Starting BoxLang with PostgreSQL...$(NC)"
	@cd boxlang/postgres && docker compose up -d
	@echo "$(GREEN)✓ BoxLang is running on http://localhost:18282$(NC)"

boxlang-mssql: mssql
	@echo "$(YELLOW)Starting BoxLang with MSSQL...$(NC)"
	@cd boxlang/mssql && docker compose up -d
	@echo "$(GREEN)✓ BoxLang is running on http://localhost:18283$(NC)"

# Adobe ColdFusion targets
# CF_VERSION can be: cf21, cf23 (default), cf25, latest
CF_VERSION ?= cf23

# ACF compiles templates into the bind-mounted webroot (masacms/WEB-INF/cfclasses).
# Classes from one ACF version break another (javax vs jakarta servlet API), so clear them on every start.
adobe-clear-cfclasses:
	@echo "$(YELLOW)Clearing Adobe ColdFusion class cache...$(NC)"
	@rm -rf masacms/WEB-INF/cfclasses

adobe-mysql: mysql adobe-clear-cfclasses
	@echo "$(YELLOW)Starting Adobe ColdFusion $(CF_VERSION) with MySQL...$(NC)"
	@cd adobe/mysql && sed -i.bak 's/target: .*/target: $(CF_VERSION)/' docker-compose.yml && docker compose build && docker compose up -d && mv docker-compose.yml.bak docker-compose.yml 2>/dev/null || true
	@echo "$(GREEN)✓ Adobe ColdFusion $(CF_VERSION) is running on http://localhost:18081$(NC)"

adobe-mariadb: mariadb adobe-clear-cfclasses
	@echo "$(YELLOW)Starting Adobe ColdFusion $(CF_VERSION) with MariaDB...$(NC)"
	@cd adobe/mariadb && sed -i.bak 's/target: .*/target: $(CF_VERSION)/' docker-compose.yml && docker compose build && docker compose up -d && mv docker-compose.yml.bak docker-compose.yml 2>/dev/null || true
	@echo "$(GREEN)✓ Adobe ColdFusion $(CF_VERSION) is running on http://localhost:18080$(NC)"

adobe-postgres: postgres adobe-clear-cfclasses
	@echo "$(YELLOW)Starting Adobe ColdFusion $(CF_VERSION) with PostgreSQL...$(NC)"
	@cd adobe/postgres && sed -i.bak 's/target: .*/target: $(CF_VERSION)/' docker-compose.yml && docker compose build && docker compose up -d && mv docker-compose.yml.bak docker-compose.yml 2>/dev/null || true
	@echo "$(GREEN)✓ Adobe ColdFusion $(CF_VERSION) is running on http://localhost:18082$(NC)"

adobe-mssql: mssql adobe-clear-cfclasses
	@echo "$(YELLOW)Starting Adobe ColdFusion $(CF_VERSION) with MSSQL...$(NC)"
	@cd adobe/mssql && sed -i.bak 's/target: .*/target: $(CF_VERSION)/' docker-compose.yml && docker compose build && docker compose up -d && mv docker-compose.yml.bak docker-compose.yml 2>/dev/null || true
	@echo "$(GREEN)✓ Adobe ColdFusion $(CF_VERSION) is running on http://localhost:18083$(NC)"

# Stop all containers
stop:
	@echo "$(YELLOW)Stopping all containers...$(NC)"
	@for dir in mysql mariadb postgres mssql; do \
		if [ -d "$$dir" ]; then \
			cd $$dir && docker compose stop 2>/dev/null || true; \
			cd ..; \
		fi \
	done
	@for engine in lucee boxlang adobe; do \
		for db in mysql mariadb postgres mssql; do \
			if [ -d "$$engine/$$db" ]; then \
				cd $$engine/$$db && docker compose stop 2>/dev/null || true; \
				cd ../..; \
			fi \
		done \
	done
	@echo "$(GREEN)✓ All containers stopped$(NC)"

# Stop and remove all containers
down:
	@echo "$(YELLOW)Stopping and removing all containers...$(NC)"
	@for dir in mysql mariadb postgres mssql; do \
		if [ -d "$$dir" ]; then \
			cd $$dir && docker compose down 2>/dev/null || true; \
			cd ..; \
		fi \
	done
	@for engine in lucee boxlang adobe; do \
		for db in mysql mariadb postgres mssql; do \
			if [ -d "$$engine/$$db" ]; then \
				cd $$engine/$$db && docker compose down 2>/dev/null || true; \
				cd ../..; \
			fi \
		done \
	done
	@echo "$(GREEN)✓ All containers removed$(NC)"

# Clean everything including volumes
clean: down
	@echo "$(YELLOW)Removing volumes...$(NC)"
	@for dir in mysql mariadb postgres mssql; do \
		if [ -d "$$dir" ]; then \
			cd $$dir && docker compose down -v 2>/dev/null || true; \
			cd ..; \
		fi \
	done
	@echo "$(GREEN)✓ Cleanup complete$(NC)"

# E2E smoke tests (see README). Each run uses its own compose project and is
# torn down afterwards. Set KEEP=1 to leave the environment running.
# ENGINE/DB/FEATURE accept comma separated lists; FEATURE=all (or unset) runs every feature.
e2e:
	@if [ -z "$(ENGINE)" ] || [ -z "$(DB)" ]; then \
		echo "$(RED)Usage: make e2e ENGINE=lucee|boxlang|adobe DB=mysql|mariadb|postgres|mssql [FEATURE=forms,..] [TAG=@x]$(NC)"; exit 1; \
	fi
	@ENGINE=$(ENGINE) DB=$(DB) CF_VERSION=$(CF_VERSION) PROJECT=$(PROJECT) FEATURE=$(FEATURE) TAG='$(TAG)' BROWSER=$(BROWSER) HEADED=$(HEADED) SLOWMO=$(SLOWMO) SHOW_REPORT=$(SHOW_REPORT) EVIDENCE=$(EVIDENCE) e2e-tests/scripts/e2e-matrix.sh

# ENGINE and/or DB optional: narrows the matrix; FULL=1 for every DB per engine.
e2e-all:
	@ENGINE=$(ENGINE) DB=$(DB) CF_VERSION=$(CF_VERSION) FULL=$(FULL) PROJECT=$(PROJECT) FEATURE=$(FEATURE) TAG='$(TAG)' BROWSER=$(BROWSER) HEADED=$(HEADED) SLOWMO=$(SLOWMO) SHOW_REPORT=$(SHOW_REPORT) EVIDENCE=$(EVIDENCE) e2e-tests/scripts/e2e-matrix.sh

# Gherkin features only (PROJECT=smoke,features runs both).
e2e-features:
	@$(MAKE) e2e PROJECT=features ENGINE=$(ENGINE) DB=$(DB) CF_VERSION=$(CF_VERSION) FEATURE=$(FEATURE) TAG='$(TAG)' BROWSER=$(BROWSER) HEADED=$(HEADED) SLOWMO=$(SLOWMO) SHOW_REPORT=$(SHOW_REPORT)

# Opens REPORT=<dir>, else reports/<ENGINE>-<DB>/html, else the most recent report.
e2e-report:
	@cd e2e-tests && \
	if [ -n "$(REPORT)" ]; then dir="$(REPORT)"; \
	elif [ -n "$(ENGINE)" ] && [ -n "$(DB)" ]; then dir="reports/$(ENGINE)-$(DB)/html"; \
	else dir=$$(ls -t reports/*/html/index.html 2>/dev/null | head -1 | xargs -n1 dirname); fi; \
	if [ -z "$$dir" ] || [ ! -f "$$dir/index.html" ]; then \
		echo "$(RED)No report found (looked in $${dir:-e2e-tests/reports/*/html}). Run make e2e first.$(NC)"; exit 1; \
	fi; \
	echo "$(CYAN)Opening $$dir$(NC)"; \
	npx playwright show-report "$$dir"
