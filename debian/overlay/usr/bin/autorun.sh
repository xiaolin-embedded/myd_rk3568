#!/bin/bash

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
	echo Hello,MYIR!
	echo "myd-lr3568-debian login" > /dev/ttyFIQ0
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
