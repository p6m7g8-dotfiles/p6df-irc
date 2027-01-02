# shellcheck shell=bash
######################################################################
#<
#
# Function: p6df::modules::irc::attach()
#
#>
######################################################################
p6df::modules::irc::attach() {

  p6df::modules::tmux::session::attach "irc"

  p6_return_void
}

######################################################################
#<
#
# Function: p6df::modules::irc::start()
#
#>
######################################################################
p6df::modules::irc::start() {

  p6df::modules::tmux::session::new "irc" "irssi"

  p6_return_void
}

######################################################################
#<
#
# Function: p6df::modules::irc::cmd()
#
#>
######################################################################
p6df::modules::irc::cmd() {

  p6df::modules::tmux::session::make "irc" "irssi"

  p6_return_void
}
