#!/bin/sh
#
# myir auto start  service
#


start_listen_task(){
	if [ ! -f /MEasyListen-DEV ];then
		echo "note: cant find MEasyListen-DEV"
		return
	fi
	/MEasyListen-DEV &
}

stop_listen_task(){ 
        killall /MEasyListen-DEV
}

start() {
	start_listen_task
	echo "myd-lr3568-buildroot login" > /dev/ttyFIQ0
	echo "myir auto start OK"
}
stop() {
	stop_listen_task
	echo "myir auto stop OK"
}
restart() {
	stop
	start
}

case "$1" in
  start)
	start
	;;
  stop)
	stop
	;;
  restart|reload)
	restart
	;;
  *)
	echo "Usage: $0 {start|stop|restart}"
	exit 1
esac

exit $?

