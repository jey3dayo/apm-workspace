cmd_setup_host_rex() {
  require_command rex

  rex skill setup
  rex skill status
  workspace_log "Host-local rex skill and hooks are set up."
}
