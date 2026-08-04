BEGIN {
  ready = ENVIRON["AWKWARD_LOCK_READY"]
  print "ready" > ready
  close(ready)
  system("sleep 2")
}
