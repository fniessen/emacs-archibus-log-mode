;;; archibus-log.el -- major mode for viewing ARCHIBUS Log files  -*- lexical-binding: t -*-

;; Copyright (C) 2016-2026 Fabrice Niessen. All rights reserved.

;; This program is free software; you can redistribute it and/or
;; modify it under the terms of the GNU General Public License as
;; published by the Free Software Foundation; either version 2 of
;; the License, or (at your option) any later version.

;; This program is distributed in the hope that it will be
;; useful, but WITHOUT ANY WARRANTY; without even the implied
;; warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR
;; PURPOSE.  See the GNU General Public License for more details.

;; You should have received a copy of the GNU General Public
;; License along with this program; if not, write to the Free
;; Software Foundation, Inc., 59 Temple Place, Suite 330, Boston,
;; MA 02111-1307 USA

;; Author: Fabrice Niessen
;; Keywords: mode archibus log file

;;; Commentary:

;; http://logging.apache.org/log4j/docs/api/org/apache/log4j/PatternLayout.html for instructions on
;; changing the information provided by the ConversionPattern.  [%d] adds date and time; [%-5p]
;; priority in a 5 character-wide column; [%l] calling method and line number; [%m] adds the message
;; itself; %n adds the platform-dependent newline character.  Removing [%l] will improve performance
;; slightly.
;; -->
;; <!DOCTYPE log4j:configuration SYSTEM "log4j.dtd">
;; <log4j:configuration xmlns:log4j="http://jakarta.apache.org/log4j/">
;; <!--
;; The file appender dictates what information appears in the archibus/WEB-INF/log/archibus.log file.
;; The [%C{1}] outputs class name, which is performance hit; for developent mode only! TODO: Remove
;; before production.

;;; Code:

;; Check out ~log4j-mode~ instead?  And nice colors at
;; https://www.jetbrains.com/resharper/help/Regular_Expressions_Assistance.html.

(defvar ablog-ignored-class-names
  '("AbstractBeanFactory"
    "AbstractTablesLoader"
    "Authenticated"
    "AutowiredAnnotationBeanPostProcessor"
    "CSSImportSimpleTag"
    "ClasspathHacker"
    "CommonHandler"
    "Config"
    "ConfigManagerImpl"
    "Context"
    ;; "ContextFilter"
    "ContextImpl"
    "DataEventTriggerTemplate"
    "DataSourceDefLoader"
    "DataSourceImpl"
    "DataSourceRestrictionConverter"
    "DataSourceSimpleTag"
    "DatabaseImpl"
    "DefaultListableBeanFactory"
    "DefaultSecurityFilterChain"
    "DispatchFilter"
    "DrawingManagementServiceImpl"
    "Engine"
    "ExpressionSqlFormatter"
    "FieldFormula"
    "FieldOperation"
    "FileHelper"
    "FileIndex"
    "FileIndex$1"
    "JSImportSimpleTag"
    "JobManagerImpl"
    "LicenseCounterImpl"
    "LicenseManagerImpl"
    "LicenseManagerLoader"
    "LicenseValuesLoader"
    "LocalizedStringsLoader"
    "LoggingPropertyPlaceholderConfigurer"
    "MithrilAuthConfigJdbcLoader"
    "MithrilAuthConfigStore"
    "MithrilBrandingConfigJdbcLoader"
    "MithrilBrandingConfigStore"
    "MithrilDiagnostics"
    "MithrilFilter"
    "MithrilFirewallAuditLogger"
    "MithrilFirewallConfigJdbcLoader"
    "MithrilFirewallConfigStore"
    "MithrilGeneralConfigJdbcLoader"
    "MithrilGeneralConfigStore"
    "MithrilSessionStore"
    "MithrilTokenServiceImpl"
    "MithrilTokenValidator"
    "NavigationPagesPublisher"
    "NotAuthenticated"
    "PanelDefLoader"
    "PooledDbDriverImpl"
    "ProjectImpl"
    "PropertiesLoaderSupport"
    "QuartzSchedulerThread"
    "QueryDefImplBase"
    "RecordPersistenceImpl"
    "RecordsPersistenceImpl"
    "RenderingFilter"
    "Report"
    "ReportBuilder"
    "ReportDefImplicitGenerator"
    "ReportDefLoader"
    "ReportDefMerger"
    "ReportDefProcessor"
    "ReportDefValidator"
    "RestrictionForFieldsImpl"
    "RestrictionParsedImpl"
    "SecretAuditInstaller"
    "SecretServiceConfig"
    "SecretServiceImpl"
    "SecretServiceInstaller"
    "SecurityControllerImpl"
    "SecurityControllerTemplate"
    "SecurityNamespaceHandler"
    "SimpleTagBase"
    "SpringSecurityCoreVersion"
    "StepImpl"
    "TablesLoaderDeleteImpl"
    "TablesLoaderUpdateImpl"
    "TransactionTemplate"
    "ViewSimpleTag"
    "WorkflowRulesContainerLoader"
    "XmlBeanDefinitionReader")
  "*Class names in this list are ignored by the log highlighter.")

(defvar ablog-highlighted-class-names
  '("AbstractApplicationContext"
    "CascadeDeleteImpl"
    "CascadeHandlerImpl"
    "CascadeUpdateImpl"
    "ConfigManagerLoader"
    "ConnectorService"
    "ContextFilter"
    "CostIndexingService"
    "DataSourceFactory"
    "DatabaseLoader"
    "DefaultSingletonBeanRegistry"
    "EscalationHandler"
    "HandleCircularReferences"
    "HelpdeskEventHandlerBase"
    "LeaseAdministrationAlertsHandler"
    "MaintenanceMobileService"
    "MoveCommonUtil"
    "MovesHandler"
    "PmScheduleGenerator"
    "PmWorkOrderGenerator"
    "PreventiveMaintenanceCommonHandler"
    "ProjectLoader"
    "StepManagerImpl"
    "WorkflowRulesContainerImpl")
  "*Class names in this list receive special highlighting.")

(defface ablog-bold-face
  '((t :weight bold))
  "Face for emphasizing status fields in log messages.")

(defface ablog-priority-face
  '((t :foreground "#17AC69"))
  "Face for log priority labels.")

(defface ablog-time-face
  '((t :foreground "#008ED1"))
  "Face for timestamps in log entries.")

(defface ablog-time-highlighted-face
  '((t :foreground "magenta"))
  "Face for timestamps in specially highlighted log entries.")

(defface ablog-time-updated-face
  '((t :foreground "#FF8001"))
  "Face for timestamps on record-update messages.")

(defface ablog-time-warning-face
  '((t :weight bold :foreground "#FB9500" :background "#FFFBD5"))
  "Face for timestamps on warning log entries.")

(defface ablog-time-error-face
  '((t :foreground "#C12E2A"))
  "Face for timestamps on error log entries.")

(defface ablog-number-of-records-face
  '((t :weight bold :foreground "blue"))
  "Face for counts of records affected by SQL statements.")

(defface ablog-time-1-record-updated-face
  '((t :weight bold :foreground "#3B8416"))
  "Face for timestamps on updates that affect one record.")

(defface ablog-msg-1-record-updated-face
  '((t :weight bold :foreground "#3B8416" :background "#EFFFEF"))
  "Face for update messages that affect one record.")

(defface ablog-time-mult-records-updated-face
  '((t :weight bold :foreground "#FF8001"))
  "Face for timestamps on updates that affect multiple records.")

(defface ablog-msg-mult-records-updated-face
  '((t :weight bold :foreground "#FF8001" :background "#EFFFEF"))
  "Face for update messages that affect multiple records.")

(defface ablog-time-no-records-updated-face
  '((t :weight bold :foreground "red"))
  "Face for timestamps on updates that affect no records.")

(defface ablog-msg-no-records-updated-face
  '((t :weight bold :foreground "red" :background "#FFEFEF"))
  "Face for update messages that affect no records.")

(defface ablog-class-name-face
  '((t :foreground "green4"))
  "Face for class names in log entries.")

(defface ablog-ignore-face
  '((t :foreground "#C9C9C9"))          ; #D4D4D4.
  "Face for log text that should be de-emphasized.")

(defface ablog-sql-insert-face
  '((t :foreground "#3B8416" :background "#E5F0CB"))
  "Face for SQL INSERT statements.")

(defface ablog-sql-select-face
  '((t :foreground "#FF8001" :background "#FFFFCC"))
  "Face for SQL SELECT statements.")

(defface ablog-sql-update-face
  '((t :foreground "#3A87AD" :background "#D9EDF7"))
  "Face for SQL UPDATE statements.")

(defface ablog-sql-delete-face
  '((t :foreground "#B94A48" :background "#F2DEDE"))
  "Face for SQL DELETE statements.")

(defface ablog-sql-alter-face
  '((t :weight bold :foreground "white" :background "#0173C7"))
  "Face for SQL schema-change statements.")

(defface ablog-highlight-face
  '((t :foreground "magenta"))
  "Face for log entries from specially highlighted classes.")

(defface ablog-highlight-id-face
  '((t :foreground "#0074E8"))
  "Face for identifiers ending in `_id'.")

(defface ablog-highlight-string-face
  '((t :weight bold :foreground "#DD00A9"))
  "Face for quoted strings in log messages.")

(defface ablog-highlight-number-face
  '((t :weight bold :foreground "#058B00"))
  "Face for numeric values in log messages.")

(defface ablog-highlight-null-face
  '((t :foreground "#737373"))
  "Face for `NULL' values in SQL statements.")

(defface ablog-warning-face
  '((t :weight bold :foreground "#715100" :background "#FFFBD5"))
  "Face for warning log entries.")

(defface ablog-error-face
  '((t :weight bold :foreground "#FF3125" :background "#FFFF88"))
  "Face for error log entries.")

(defface ablog-stack-trace-archibus-face
  '((t :weight bold :foreground "#C12E2A"))
  "Face for Archibus frames in Java stack traces.")

(defface ablog-stack-trace-face
  '((t :foreground "#C12E2A"))
  "Face for frames in Java stack traces.")

(defface ablog-separator-face
  '((t :overline "red" :background "#FFF3F3"))
  "Face for separators between log sections.")

(defface ablog-sub-separator-face
  '((t :overline "red"))
  "Face for separators between subrequests in a click operation.")

(defface ablog-stack-trace-separator-face
  '((t :overline "red" :foreground "#C9C9C9"))
  "Face for separator lines within Java stack traces.")

;; Constants.
(defconst ablog-error-regexp
  "\\(\\[ERROR\\]\\|ruleFailed\\|Rule.* failed\\)"
  "Regexp matching error markers in Archibus log entries.")

(defconst ablog-sql-read-or-change-regexp
  "\\(DbConnectionImpl\\|ArSqlUtils\\)"
  "Regexp matching log entries from SQL-related classes.")

(defconst ablog-sql-read-regexp
  "\\(DbConnectionImpl\\|ArSqlUtils\\)\\] - \\[ *\\([Ss][Ee][Ll][Ee][Cc][Tt]\\) "
  "Regexp matching SELECT statements in Archibus logs.")

(defconst ablog-sql-change-regexp
  "\\(DbConnectionImpl\\|ArSqlUtils\\).*\\([Ii][Nn][Ss][Ee][Rr][Tt] [Ii][Nn][Tt][Oo]\\|[Uu][Pp][Dd][Aa][Tt][Ee]\\|[Dd][Ee][Ll][Ee][Tt][Ee] [Ff][Rr][Oo][Mm]\\|[Aa][Ll][Tt][Ee][Rr]\\|MERGE\\|merge\\|Merge\\|TRUNCATE TABLE\\|TRUNCATE table\\|BEGIN EXECUTE IMMEDIATE\\|CREATE INDEX\\|CREATE OR REPLACE VIEW\\|CREATE VIEW\\|ALTER VIEW\\|DROP VIEW\\) "
  "Regexp matching SQL write and schema-change statements in Archibus logs.")

;;; Key map.
(defvar ablog-map
  (let ((map (make-sparse-keymap))
        (bindings '(("D" . ablog-previous-read-or-change)
                    ("d" . ablog-next-read-or-change)
                    ("R" . ablog-previous-read)
                    ("r" . ablog-next-read)
                    ("W" . ablog-previous-change)
                    ("w" . ablog-next-change)
                    ("E" . ablog-previous-error)
                    ("e" . ablog-next-error)
                    ("H" . ablog-previous-highlighted-class)
                    ("h" . ablog-next-highlighted-class)
                    ("C-a" . ablog-move-beginning-of-line)
                    ("C-c w" . ablog-kill-ring-save-sql-command)
                    ("H-w" . ablog-kill-ring-save-sql-command)
                    ("M-²" . ablog-kill-ring-save-sql-command)
                    ("C-x C-j" . nil)))) ; Disable dired-jump.

    ;; Set parent map for ablog-map.
    (set-keymap-parent map special-mode-map)

    ;; Define key bindings.
    (dolist (binding bindings)
      (define-key map (kbd (car binding)) (cdr binding)))

    map)
  "Keymap for `ablog-mode' buffers.")

(defun ablog-highlight-fields ()
  "Add font-lock rules for Archibus log syntax in the current buffer."
  (interactive)

  (setq font-lock-multiline t)

  (font-lock-add-keywords
   nil
   '(("\\[\\([^\]]*\\)\\]\\[\\([0-9-]* \\)\\([0-9:]*\\)\\(,[0-9]*\\)\\]\\[\\([^\]]*\\)\\] - \\[.*\\]"
      (1 'ablog-priority-face)
      (2 'ablog-ignore-face)
      (3 'ablog-time-face)
      (4 'ablog-ignore-face)
      (5 'ablog-class-name-face))))
  (font-lock-add-keywords
   nil
   '(("\\(	at .*\\)\\((\\)\\(.*.java\\):\\(.*\\)\\()\\)"
      (1 'ablog-stack-trace-face)
      (2 'ablog-ignore-face)
      (3 'ablog-class-name-face)
      (4 'ablog-time-face)
      (5 'ablog-ignore-face))))
  (font-lock-add-keywords
   nil
   '(("\\(	at com.archibus.\\)\\(.*\\)\\.\\(.*\\)\\((\\)\\(.*.java\\):\\(.*\\)\\()\\)"
      (1 'ablog-stack-trace-face)
      (2 'ablog-stack-trace-archibus-face)
      (3 'ablog-time-face)
      (4 'ablog-ignore-face)
      (5 'ablog-class-name-face)
      (6 'ablog-time-face)
      (7 'ablog-ignore-face))))
  (font-lock-add-keywords
   nil
   `((,(concat "\\[\\([^\]]*\\)\\]\\[\\([^\]]*\\)\\]\\["
               (regexp-opt ablog-ignored-class-names 'paren)
               "\\] - \\[\\(.*\\)\\]")
      (1 'ablog-ignore-face)
      (2 'ablog-ignore-face)
      (3 'ablog-ignore-face)
      (4 'ablog-ignore-face))))
  (font-lock-add-keywords
   nil
   '(("\\[\\([^\]]*\\)\\]\\[\\([^\]]*\\)\\]\\[\\(DbConnectionImpl\\)\\] - \\[\\(SET CONCAT_NULL_YIELDS_NULL OFF.*\\|Updated: -1 records\\|\\*\\*\\*COMMIT\\*\\*\\*\\)\\]"
      (1 'ablog-ignore-face)
      (2 'ablog-ignore-face)
      (3 'ablog-ignore-face)
      (4 'ablog-ignore-face))))
  (font-lock-add-keywords
   nil
   `((,(concat "\\[\\([^\]]*\\)\\]\\[\\([0-9-]* \\)\\([0-9:]*\\)\\(,[0-9]*\\)\\]\\["
               (regexp-opt ablog-highlighted-class-names 'paren)
               "\\] - \\[\\(.*\\)\\]")
      (1 'ablog-priority-face)
      (2 'ablog-ignore-face)
      (3 'ablog-time-highlighted-face)
      (4 'ablog-ignore-face)
      (5 'ablog-class-name-face)
      (6 'ablog-highlight-face))))
  (font-lock-add-keywords
   nil
   '(("\\[\\([^\]]*\\)\\]\\[\\([0-9-]* \\)\\([0-9:]*\\)\\(,[0-9]*\\)\\]\\[\\(DbConnectionImpl\\)\\] - \\[\\(Updated: \\)\\(1\\)\\( records\\)\\]"
      (1 'ablog-priority-face)
      (2 'ablog-ignore-face)
      (3 'ablog-time-1-record-updated-face)
      (4 'ablog-ignore-face)
      (5 'ablog-class-name-face)
      (6 'font-lock-keyword-face)
      (7 'ablog-msg-1-record-updated-face)
      (8 'ablog-msg-1-record-updated-face))))
  (font-lock-add-keywords
   nil
   '(("\\[\\([^\]]*\\)\\]\\[\\([0-9-]* \\)\\([0-9:]*\\)\\(,[0-9]*\\)\\]\\[\\(DbConnectionImpl\\)\\] - \\[\\(Updated: \\)\\([0-9]*\\)\\( records\\)\\]"
      (1 'ablog-priority-face)
      (2 'ablog-ignore-face)
      (3 'ablog-time-mult-records-updated-face)
      (4 'ablog-ignore-face)
      (5 'ablog-class-name-face)
      (6 'font-lock-keyword-face)
      (7 'ablog-msg-mult-records-updated-face)
      (8 'ablog-msg-mult-records-updated-face))))
  (font-lock-add-keywords
   nil
   '(("\\[\\([^\]]*\\)\\]\\[\\([0-9-]* \\)\\([0-9:]*\\)\\(,[0-9]*\\)\\]\\[\\(DbConnectionImpl\\)\\] - \\[\\(Updated: \\)\\(1\\)\\( record\\)\\(s\\)\\]"
      (1 'ablog-priority-face)
      (2 'ablog-ignore-face)
      (3 'ablog-time-1-record-updated-face)
      (4 'ablog-ignore-face)
      (5 'ablog-class-name-face)
      (6 'font-lock-keyword-face)
      (7 'ablog-msg-1-record-updated-face)
      (8 'ablog-msg-1-record-updated-face)
      (9 'ablog-ignore-face))))
  (font-lock-add-keywords
   nil
   '(("\\[\\([^\]]*\\)\\]\\[\\([0-9-]* \\)\\([0-9:]*\\)\\(,[0-9]*\\)\\]\\[\\(DbConnectionImpl\\)\\] - \\[\\(Updated: \\)\\(0\\)\\( records\\)\\]"
      (1 'ablog-priority-face)
      (2 'ablog-ignore-face)
      (3 'ablog-time-no-records-updated-face)
      (4 'ablog-ignore-face)
      (5 'ablog-class-name-face)
      (6 'font-lock-keyword-face)
      (7 'ablog-msg-no-records-updated-face)
      (8 'ablog-msg-no-records-updated-face))))
  (font-lock-add-keywords
   nil
   '(("\\[\\([^\]]*\\)\\]\\[\\([0-9-]* \\)\\([0-9:]*\\)\\(,[0-9]*\\)\\]\\[\\(DbConnectionImpl\\|ArSqlUtils\\)\\] - \\[\\([a-zA-Z ]?\\(INSERT\\|insert\\|Insert\\) .*\\)\\]"
      (1 'ablog-priority-face)
      (2 'ablog-ignore-face)
      (3 'ablog-time-face)
      (4 'ablog-ignore-face)
      (5 'ablog-class-name-face)
      (6 'ablog-sql-insert-face))))
  (font-lock-add-keywords
   nil
   '(("\\[\\([^\]]*\\)\\]\\[\\([0-9-]* \\)\\([0-9:]*\\)\\(,[0-9]*\\)\\]\\[\\(DbConnectionImpl\\|ArSqlUtils\\)\\] - \\[\\(\\*\\*\\*\\*\\*\\*\\* user_pwd \\*\\*\\*\\*\\*\\*\\*.*\\)\\]"
      (1 'ablog-priority-face)
      (2 'ablog-ignore-face)
      (3 'ablog-time-face)
      (4 'ablog-ignore-face)
      (5 'ablog-class-name-face)
      (6 'ablog-sql-insert-face))))
  (font-lock-add-keywords
   nil
   '(("\\[\\([^\]]*\\)\\]\\[\\([0-9-]* \\)\\([0-9:]*\\)\\(,[0-9]*\\)\\]\\[\\(DbConnectionImpl\\|ArSqlUtils\\)\\] - \\[\\( ?\\(SELECT\\|select\\|Select\\) .*\\)\\]"
      (1 'ablog-priority-face)
      (2 'ablog-ignore-face)
      (3 'ablog-time-face)
      (4 'ablog-ignore-face)
      (5 'ablog-class-name-face)
      (6 'ablog-sql-select-face))))
  (font-lock-add-keywords
   nil
   '(("\\[\\([^\]]*\\)\\]\\[\\([0-9-]* \\)\\([0-9:]*\\)\\(,[0-9]*\\)\\]\\[\\(DbConnectionImpl\\|ArSqlUtils\\)\\] - \\[\\( *\\(UPDATE\\|update\\|Update\\|MERGE\\|merge\\|Merge\\) .*\\)\\]"
      (1 'ablog-priority-face)
      (2 'ablog-ignore-face)
      (3 'ablog-time-face)
      (4 'ablog-ignore-face)
      (5 'ablog-class-name-face)
      (6 'ablog-sql-update-face))))
  (font-lock-add-keywords
   nil
   '(("\\[\\([^\]]*\\)\\]\\[\\([0-9-]* \\)\\([0-9:]*\\)\\(,[0-9]*\\)\\]\\[\\(DbConnectionImpl\\|ArSqlUtils\\)\\] - \\[\\( ?\\(ALTER\\|alter\\|Alter\\|TRUNCATE TABLE\\|BEGIN EXECUTE IMMEDIATE\\|CREATE INDEX\\|CREATE OR REPLACE VIEW\\|CREATE VIEW\\|ALTER VIEW\\) .*\\)\\]"
      (1 'ablog-priority-face)
      (2 'ablog-ignore-face)
      (3 'ablog-time-face)
      (4 'ablog-ignore-face)
      (5 'ablog-class-name-face)
      (6 'ablog-sql-alter-face))))
  (font-lock-add-keywords
   nil
   '(("\\[\\([^\]]*\\)\\]\\[\\([0-9-]* \\)\\([0-9:]*\\)\\(,[0-9]*\\)\\]\\[\\(DbConnectionImpl\\|ArSqlUtils\\)\\] - \\[\\(.*\\(DROP INDEX\\|DROP VIEW\\) .*\\)\\]"
      (1 'ablog-priority-face)
      (2 'ablog-ignore-face)
      (3 'ablog-time-face)
      (4 'ablog-ignore-face)
      (5 'ablog-class-name-face)
      (6 'ablog-sql-alter-face))))
  (font-lock-add-keywords
   nil
   '(("\\[\\([^\]]*\\)\\]\\[\\([0-9-]* \\)\\([0-9:]*\\)\\(,[0-9]*\\)\\]\\[\\(DbConnectionImpl\\|ArSqlUtils\\)\\] - \\[\\( ?\\(DELETE\\|delete\\|Delete\\) .*\\)\\]"
      (1 'ablog-priority-face)
      (2 'ablog-ignore-face)
      (3 'ablog-time-face)
      (4 'ablog-ignore-face)
      (5 'ablog-class-name-face)
      (6 'ablog-sql-delete-face))))
  (font-lock-add-keywords
   nil
   '(("\\[\\([^\]]*\\)\\]\\[\\([0-9-]* \\)\\([0-9:]*\\)\\(,[0-9]*\\)\\]\\[\\([^\]]*\\)\\] - \\[\\(\\*\\*\\*ROLLBACK\\*\\*\\*\\)\\]"
      (1 'ablog-ignore-face)
      (2 'ablog-time-error-face)
      (3 'ablog-time-error-face)
      (4 'ablog-ignore-face)
      (5 'ablog-class-name-face)
      (6 'ablog-error-face))))

  ;; At the end, they must preempt previously applied colors...
  (font-lock-add-keywords
   nil
   '(("\\[\\(WARN \\)\\]\\[\\([0-9-]* \\)\\([0-9:]*\\)\\(,[0-9]*\\)\\]\\[\\([^\]]*\\)\\] - \\[\\(.*\\)\\]"
      (1 'ablog-warning-face)
      (2 'ablog-time-warning-face)
      (3 'ablog-time-warning-face)
      (4 'ablog-ignore-face)
      (5 'ablog-class-name-face)
      (6 'ablog-warning-face))))
  (font-lock-add-keywords
   nil
   '(("\\(workflow rule = .*\\|Result message = .*\\|com.archibus.utility.ExceptionBase\\|.*SQL.*Exception: .*\\|Caused by: .*\\)"
      (1 'ablog-error-face))))
  (font-lock-add-keywords
   nil
   '(("\\[\\(ERROR\\)\\]\\[\\([0-9-]* \\)\\([0-9:]*\\)\\(,[0-9]*\\)\\]\\[\\([^\]]*\\)\\] - \\[\\(.*\\)"
                                        ; Final bracket is not always present.
      (1 'ablog-error-face)
      (2 'ablog-time-error-face)
      (3 'ablog-time-error-face)
      (4 'ablog-ignore-face)
      (5 'ablog-class-name-face)
      (6 'ablog-error-face))))
  ;; (font-lock-add-keywords
  ;;  nil
  ;;  '(("\\('[^']*'\\)"
  ;;     (1 'ablog-time-face))))
  (font-lock-add-keywords
   nil
   '(("\\(\\[DEBUG\\]\\[[0-9-]* [0-9:]*,[0-9]*\\]\\[ContextFilter\\] - \\[\\+\\+\\+\\+\\+\\+\\+\\+\\+\\+ Request=\\[.*\\)"
      (1 'ablog-sub-separator-face))))
  ;; (font-lock-add-keywords
  ;;  nil
  ;;  '(("\\[\\(DEBUG\\)\\]\\[\\([0-9-]* \\)\\([0-9:]*\\)\\(,[0-9]*\\)\\]\\[\\(ContextFilter\\)\\] - \\[\\(\\+\\+\\+\\+\\+\\+\\+\\+\\+\\+ Request=\\[\\)"
  ;;     (1 'ablog-priority-face)
  ;;     (2 'ablog-ignore-face)
  ;;     (3 'ablog-time-highlighted-face)
  ;;     (4 'ablog-ignore-face)
  ;;     (5 'ablog-class-name-face)
  ;;     (6 'ablog-highlight-face))))

  ;; Highlight dates which are clearly in the future (maybe wrong timestamps?).
  (font-lock-add-keywords
   nil
   '((ablog--future-date-matcher (2 'ablog-error-face))))

  ;; Highlight times which are out of normal working hours (maybe wrong timestamps?)
  (highlight-regexp " 0[01234567][[:digit:]]:[[:digit:]][[:digit:]]:[[:digit:]][[:digit:]]['\"]" 'ablog-error-face)
  (highlight-regexp " 2[01234]:[[:digit:]][[:digit:]]:[[:digit:]][[:digit:]]['\"]" 'ablog-error-face)

  ;; Highlight extra regexps.
  (highlight-regexp "Web Central build number: [0-9._]+" 'ablog-highlight-number-face)
  (highlight-regexp "Java version: [0-9._]+" 'ablog-highlight-number-face)
  (highlight-regexp "[a-z_]+_id" 'ablog-highlight-id-face)
  (highlight-regexp "status ?=" 'ablog-bold-face)
  (highlight-regexp "\.status" 'ablog-bold-face)
  (highlight-regexp "\\(= ?\\|, \\)[0-9.]*" 'ablog-highlight-number-face) ; '=', ' =' or ' ,' before numbers.
  (highlight-regexp "'[a-zA-Z0-9.,_@/: %()>-]*'" 'ablog-highlight-string-face)
  (highlight-regexp "NULL" 'ablog-highlight-null-face)
  (highlight-regexp "%[0-9][0-9]*" 'ablog-error-face)
                                        ; Problem with '@' in the metric name:
                                        ; the database query is using '%40'
                                        ; rather than '@'.
  (highlight-regexp "at .*invoke0.*" 'ablog-stack-trace-separator-face)
  (highlight-regexp ", database=\\[\\(security\\|schema\\|data\\)\\]" 'ablog-ignore-face))

(defun ablog--future-date-matcher (limit)
  "Find a quoted ISO date later than today before LIMIT.
Leave match data for the date in group 2."
  (let ((today (format-time-string "%Y-%m-%d")))
    (catch 'found
      (while (re-search-forward
              "\\(['\"]\\)\\([[:digit:]]\\{4\\}-[[:digit:]]\\{2\\}-[[:digit:]]\\{2\\}\\)\\1"
              limit t)
        (when (string> (match-string-no-properties 2) today)
          (throw 'found t)))
      nil)))

(defvar ablog-hook nil
  "Hook run after a buffer enters `ablog-mode'.")

(define-derived-mode ablog-mode text-mode "ABLog"
  "Major mode for viewing Archibus log files.

The buffer is read-only.  Key bindings:
\\{ablog-map}"
  :group 'ablog

  ;; Initialization.
  (setq-local cursor-type 'box)
  (setq-local mode-name "ARCHIBUS-Log")
  (read-only-mode 1)
  (use-local-map ablog-map)
  (setq-local scroll-margin 6)

  ;; Anzu setup.
  (when (featurep 'anzu)
    (setq-local anzu-search-threshold 1000))

  ;; Highlighting fields.
  (ablog-highlight-fields)

  ;; Automatic modes.
  (when (featurep 'hl-line)
    (hl-line-mode))

  (when (featurep 'auto-highlight-symbol)
    (add-to-list 'ahs-modes 'ablog)
    (auto-highlight-symbol-mode))

  ;; Run hooks.
  (run-hooks 'ablog-hook)

  ;; Display separator line.
  ;; (ablog-display-separator-line)

  (ablog-display-count-errors))

;;;###autoload
(add-to-list 'auto-mode-alist '("archibus\\.log\\'" . ablog-mode))

(defconst ablog-idle-interval 3
  "Minimum timestamp gap, in seconds, for displaying a separator.")

(defun ablog-display-separator-line ()
  "Display separators above log lines after timestamp gaps.
A separator is displayed when the gap exceeds `ablog-idle-interval'."
  (interactive)
  (message "Adding separator lines... (This can take a while)")
  (save-excursion
    (goto-char (point-min))
    (let ((last nil) ov)
      (while (re-search-forward "[0-9]\\{4\\}-\\(?:0[1-9]\\|1[0-2]\\)-[0-3][0-9] [0-2][0-9]:[0-5][0-9]:[0-5][0-9]" nil t)
        (when last
          (let ((time-diff (- (float-time (date-to-time (match-string 0)))
                              (float-time (date-to-time last)))))
            (when (> time-diff ablog-idle-interval)
              (setq ov (make-overlay (line-beginning-position) (line-end-position)))
              (overlay-put ov 'face 'ablog-separator-face))))
        (setq last (match-string 0)))))
  (message "Adding separator lines... Done"))

(defun ablog-error-navigation (direction)
  "Search for an error in DIRECTION and display its position in the error count.
DIRECTION must be 1 to search forward or -1 to search backward."
  (let ((case-fold-search nil))
    (if (re-search-forward ablog-error-regexp nil t direction)
        (progn
          (narrow-to-region (point-min) (line-end-position))
          (let ((current-count (ablog-count-errors)))
            (widen)
            (message "%d of %d errors" current-count (ablog-count-errors))))
      (message (if (= direction 1) "No more errors" "No previous errors")))))

(defun ablog-previous-error ()
  "Move to the previous error and display its position in the error count."
  (interactive)
  (beginning-of-line)
  (ablog-error-navigation -1))

(defun ablog-next-error ()
  "Move to the next error and display its position in the error count."
  (interactive)
  (ablog-error-navigation 1))

(defun ablog-previous-read-or-change ()
  "Move to the previous SQL read or change entry."
  (interactive)
  (move-beginning-of-line nil)
  (let ((case-fold-search nil))
    (search-backward-regexp ablog-sql-read-or-change-regexp)
    (search-forward-regexp ablog-sql-read-or-change-regexp))
                                        ; Go to the end of the searched pattern.
  )

(defun ablog-next-read-or-change ()
  "Move to the next SQL read or change entry."
  (interactive)
  (search-forward-regexp ablog-sql-read-or-change-regexp))

(defun ablog-previous-read ()
  "Move to the previous SQL SELECT entry."
  (interactive)
  (move-beginning-of-line nil)
  (search-backward-regexp ablog-sql-read-regexp)
  (search-forward-regexp ablog-sql-read-regexp)
                                        ; Go to the end of the searched pattern.
  )

(defun ablog-next-read ()
  "Move to the next SQL SELECT entry."
  (interactive)
  (search-forward-regexp ablog-sql-read-regexp))

(defun ablog-previous-change ()
  "Move to the previous SQL write or schema-change entry."
  (interactive)
  (move-beginning-of-line nil)
  (search-backward-regexp ablog-sql-change-regexp)
  (search-forward-regexp ablog-sql-change-regexp)
                                        ; Go to the end of the searched pattern.
  )

(defun ablog-next-change ()
  "Move to the next SQL write or schema-change entry."
  (interactive)
  (search-forward-regexp ablog-sql-change-regexp))

(defun ablog-previous-highlighted-class ()
  "Move to the previous entry from a specially highlighted class."
  (interactive)
  (move-beginning-of-line nil)
  (search-backward-regexp (concat "\\[" (regexp-opt ablog-highlighted-class-names 'paren) "\\]")))

(defun ablog-next-highlighted-class ()
  "Move to the next entry from a specially highlighted class."
  (interactive)
  (move-beginning-of-line nil)
  (forward-line 1)
  (search-forward-regexp (concat "\\[" (regexp-opt ablog-highlighted-class-names 'paren) "\\]")))

;;; Extra: ---------------------------------------------------------------------

(defun ablog-move-beginning-of-line ()
  "Move point to the message text on the current log line."
  (interactive)
  (move-beginning-of-line nil)
  (search-forward "] - ["))

;; XXX See https://www.reddit.com/r/emacs/comments/4rif8d/emacs_lisp_listnonmatchinglines/?

(defun ablog-hide-lines-not-matching-sql (beg end)
  "Hide non-DbConnectionImpl lines and routine database messages.
BEG and END are ignored; filtering applies to the whole buffer."
  (interactive "r")
  ;; (if (use-region-p) ...
  ;; (hide-lines-matching (regexp-opt ablog-ignored-class-names 'paren))
  ;; (hide-lines-matching "DataSourceDefLoader")
  ;; (hide-lines-matching "SecurityControllerTemplate")
  ;; (hide-lines-matching "RenderingFilter")
  (hide-lines-not-matching "DbConnectionImpl")
  (hide-lines-matching " - \\[SET CONCAT_NULL_YIELDS_NULL OFF")
  (hide-lines-matching " - \\[Updated: -1 records")
  (hide-lines-matching " - \\[\\*\\*\\*COMMIT\\*\\*\\*"))

(defun org-copy-visible (beg end)
  "Copy visible text between BEG and END to the kill ring."
  (interactive "r")
  (let ((result ""))
    (while (/= beg end)
      (when (get-char-property beg 'invisible)
	    (setq beg (next-single-char-property-change beg 'invisible nil end)))
      (let ((next (next-single-char-property-change beg 'invisible nil end)))
	    (setq result (concat result (buffer-substring beg next)))
	    (setq beg next)))
    (kill-new result)))

(defun ablog-hide-lines-not-matching-sql-writes (beg end)
  "Hide non-DbConnectionImpl and SELECT lines from the whole buffer.
BEG and END are ignored; database setup and commit messages are hidden too."
  (interactive "r")
  (ablog-hide-lines-not-matching-sql beg end)
  (hide-lines-matching "DbConnectionImpl\\] - \\[ ?SELECT"))

(defun ablog-show-all-lines ()
  "Show all lines hidden by the line-hiding commands."
  (interactive)
  (hide-lines-show-all))

(defun ablog-show-error ()
  "Keep error and stack-trace lines, deleting all other lines.
XXX The current buffer must be writable. XXX"
  (interactive)
  (save-excursion
    (goto-char (point-min))
    (keep-lines "^\\(\\[ERROR\\]\\|	at \\|	...\\|Caused by: \\)")))

(defun ablog-count-errors ()
  "Return the number of `[ERROR]' markers in the current buffer."
  (interactive)
  (save-excursion
    (goto-char (point-min))
    (count-matches "\\[ERROR\\]")))

(defun ablog-display-count-errors ()
  "Display the number of `[ERROR]' markers in the echo area."
  (interactive)
  (message "%d [ERROR] found" (ablog-count-errors)))

(defun ablog-delete-leading-output-columns ()
  "Remove the recognized log prefix from each matching line.
XXX The timestamp pattern is fixed to 2017-05-31 11:52:01,093. XXX"
  (interactive)
  (save-excursion
    (while (re-search-forward "^\\(\\[[A-Z ]*\\]\\[2017-05-31 11:52:01,093\\]\\[[[:alnum:]]*\\] - \\)" nil t)
      (replace-match ""))))

(defun ablog-kill-ring-save-sql-command ()
  "Copy the current SQL command to the kill ring without removing it.
The command is expected to end with `, database=[data]]'."
  (interactive)
  (save-excursion
    (let ((beg (progn (beginning-of-line)
                      (search-forward "[")
                      (forward-char 1)
                      (search-forward "[")
                      (forward-char 1)
                      (search-forward "[")
                      (forward-char 1)
                      (search-forward "[")
                      (point)))
          (end (progn (end-of-line)
                      (search-backward ", database=[data]]") ; For ARCHIBUS 23+.
                      (point))))
      (copy-region-as-kill beg end)
      (message "Copied the current SQL command"))))

(provide 'ablog)

;;; archibus-log.el ends here
