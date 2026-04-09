alias klog=filter_journal_log
alias k='sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl'
alias kubectl='sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl'
alias kg='sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl get'
alias kgpod='sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl get pod'
alias kexec=exec_pod
alias kup=sup_ss_pod
alias kdown=sdown_ss_pod
alias pidpod=pid_pod
alias pidpodn=pid_pods_in_namespace
alias pidpodw=pidpod_wide

alias statpod=stat_pod
alias statnode='sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl describe node'
alias lspod='sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl get pod -A -o wide'
alias lssvc='sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl get service -A -o wide'
alias lsdep='sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl get deployments -A -o wide'
alias lsss='sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl get statefulset -A -o wide'
alias lsrs='sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl get replicaset -A -o wide'
alias lsds='sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl get daemonset -A -o wide'
alias lsevt='sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl get events -A'
alias lsk3s='sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl cluster-info'

alias kcurl='sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl run curl-test --rm -it --image=curlimages/curl -- sh'

alias helm='sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/helm'
alias llhm='sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/helm list --all-namespaces'
alias lshm='sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/helm repo list'
alias stathm='sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/helm show values'

alias llpod=ll_pod

alias toppod='sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl top pod -A  --containers --use-protocol-buffers'
alias topnode='sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl top node'

alias tailpod=tail_pod
alias portfwd=port_forward

alias dnetstat=netstat_docker

alias sos=kook

# pdsh setting
export PDSH_RCMD_TYPE=ssh

# key based auth config to load your ssh private key
if ! pgrep -u "$USER" ssh-agent > /dev/null; then
   ssh-agent -s > ~/.ssh-agent-thing
fi

if [[ "$SSH_AGENT_PID" == "" ]]; then
   eval "$(<~/.ssh-agent-thing)"
   ssh-add ~/.ssh/id-rsa
fi


# input args $1=logging unit e.g k3s; $2=duration e.g 1h, 1d
function filter_journal_log() {
    local unit="${1:-k3s.service}"   # Default to k3s.service if no unit is provided
    local duration="${2:-24h}"      # Default to 24 hours if no duration is provided
    echo "Fetching system/journal logs for unit: ${unit}, duration: ${duration}"
    journalctl -u "$unit" --since "$duration ago"
}


# input args $1=podname; $2=from port; $3=target host port"
function port_forward () {
    read -p "CAUTION! Do you really want to proceed? (yes/no)" response
    if [[ "$response" == "yes" ||  "$response" == "Yes" ||  "$response" == "YES" ]]; then
      local podname=$1
      local port=$2
      local hostport=$3
      local namespace=$(sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl get pods -A | grep -m 1 "$podname" | awk '{print $1}')
      if [ -z "$namespace" ]; then
         echo "Pod not found"
      else 
	 echo "Port forwarding added for pod $podname port: $port -> host port: $hostport"
	 echo "**To undo this action, you have to kill the process by querying pid with command"
	 echo "ps -ef|grep forward and run the kill command with the pid"
         sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl -n $namespace port-forward --address 0.0.0.0 $podname $port:$hostport
      fi
    fi
}

# input args $1=podname
function exec_pod () {
    local podname=$1
    local namespace=$(sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl get pods -A | grep -m 1 "$podname" | awk '{print $1}')
    if [ -z "$namespace" ]; then
       echo "Pod not found"
    else 
       echo "*To undo this action you have to type exit to exit out of the pod shell"
       sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl exec -it -n $namespace $podname -- bash || sudo KUBECONFIG=/home/k3s/.kube/k3s.yaml /usr/local/bin/k3s kubectl exec -it -n $namespace $podname -- sh
    fi
}

# input args $1=podname
function pid_pod () {
    echo "List of all pids running in the pod $podname"
    local podname=$1
    local namespace=$(sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl get pods -A | grep -m 1 "$podname" | awk '{print $1}')
    poduid=$(sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl get pods -n $namespace $podname -o json | jq -r '.metadata.uid')
    podqos=$(sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl get pods -n $namespace $podname -o json | jq -r '.status.qosClass')
    #if [[ "$podqos" == "Burstable" ]]; then
    #   cat /sys/fs/cgroup/system.slice/k3s.service/kubepods/*/pod${poduid}/*/cgroup.procs
    #elif [[ "$podqos" == "Guaranteed" ]]; then
    #   cat /sys/fs/cgroup/system.slice/k3s.service/kubepods/pod${poduid}/*/cgroup.procs
    #fi

 # Convert pod UID to systemd escaped form
    escaped_uid="${poduid//-/_}"
    if [[ "$podqos" == "Burstable" ]]; then
       cat /sys/fs/cgroup/kubepods.slice/kubepods-burstable.slice/kubepods-burstable-pod${escaped_uid}.slice/*/cgroup.procs
    elif [[ "$podqos" == "Guaranteed" ]]; then
       cat /sys/fs/cgroup/kubepods.slice/kubepods-guaranteed.slice/kubepods-guaranteed-pod${escaped_uid}.slice/*/cgroup.procs 
    fi
}


# input args $1=namespace
function pid_pods_in_namespace () {
    local namespace=$1
    echo "Listing all PIDs for pods in namespace $namespace"

    # Get all pod names in the specified namespace
    local podnames=$(sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl get pods -n $namespace -o jsonpath='{.items[*].metadata.name}')

    # Convert pod UID to systemd escaped form
    escaped_uid="${poduid//-/_}"
    for podname in $podnames; do
        echo "List of all PIDs running in the pod $podname"
        poduid=$(sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl get pods -n $namespace $podname -o json | jq -r '.metadata.uid')
        podqos=$(sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl get pods -n $namespace $podname -o json | jq -r '.status.qosClass')
        if [[ "$podqos" == "Burstable" ]]; then
            cat /sys/fs/cgroup/kubepods.slice/kubepods-burstable.slice/kubepods-burstable-pod${escaped_uid}.slice/*/cgroup.procs
        elif [[ "$podqos" == "Guaranteed" ]]; then
            cat /sys/fs/cgroup/kubepods.slice/kubepods-pod${escaped_uid}.slice/*/cgroup.procs 
        fi
    done
}

# input args $1=podname
function ll_pod () {
    echo "uid, namespace, name, containerName, qosClass, requestsCpu, requestsMemory, limitsCpu, limitsMemory"
    sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl get pods -A --field-selector=status.phase==Running -o json | jq -r '.items[] | .metadata.uid + "," + .metadata.namespace + "," + .metadata.name + "," + .status.qosClass + "," +  (.spec.containers[] | .name + "," + .resources.requests.cpu + "," + .resources.requests.memory + "," + .resources.limits.cpu + "," + .resources.limits.memory)'
}

# input args $1=podname
function stat_pod () {
    local podname=$1
    local namespace=$(sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl get pods -A | grep -m 1 "$podname" | awk '{print $1}')
    if [ -z "$namespace" ]; then
       echo "Pod not found"
    else 
       sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl describe pod -n $namespace $podname
    fi
}

# input args $1=podname
function tail_pod () {
    local podname=$1
    local namespace=$(sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl get pods -A | grep -m 1 "$podname" | awk '{print $1}')
    if [ -z "$namespace" ]; then
       echo "Pod not found"
    else 
       sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl logs -f -n $namespace $podname
    fi
}

# input args $1=podname
function sdown_ss_pod () {
    read -p "CAUTION! Do you really want to proceed? (yes/no)" response
    if [[ "$response" == "yes" ||  "$response" == "Yes" ||  "$response" == "YES" ]]; then
       local podname=$1
       local ssname=$(sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl get statefulset -A | grep -m 1 "$podname" | awk '{print $2}')
       local namespace=$(sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl get statefulset -A | grep -m 1 "$podname" | awk '{print $1}')
       if [ -z "$namespace" ]; then
          echo "No statefulset found matching the pod name"
       else 
	  echo "Scaling down statefuleset ${ssname}"
	  echo "*To undo this action you have to run the corresponding kup alias to scale up with the same pod name as input arg"
          sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl -n $namespace scale statefulset $ssname --replicas=0
       fi
    fi
}

# input args $1=podname
function sup_ss_pod () {
    read -p "CAUTION! Do you really want to proceed? (yes/no)" response
    if [[ "$response" == "yes" ||  "$response" == "Yes" ||  "$response" == "YES" ]]; then
       local podname=$1
       local ssname=$(sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl get statefulset -A | grep -m 1 "$podname" | awk '{print $2}')
       local namespace=$(sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl get statefulset -A | grep -m 1 "$podname" | awk '{print $1}')
       if [ -z "$namespace" ]; then
          echo "No statefulset found matching the pod name"
       else 
	  echo "Scaling up statefuleset ${ssname}"
	  echo "*To undo this action you have to run the corresponding kdown alias to scale down with the same pod name as input arg"
          sudo KUBECONFIG=/root/.kube/k3s.yaml /usr/local/bin/k3s kubectl -n $namespace scale statefulset $ssname --replicas=1
       fi
    fi
}


# input args $1=podname
function pidpod_wide () {
	local podname=$1
	pidpod ${podname}  2> /dev/null|grep -v List|xargs ps -p
}


# input args $1=containername
function netstat_docker () {
	local containername=$1
	docker inspect --format '{{.State.Pid}} {{printf "%.13s" .ID}} {{.Name}}' "$containername"| while read dockpid dockid dockname
		do
		echo $dockid $dockname
		sudo nsenter -t $dockpid -n netstat -pan | grep ESTABLISHED
	done
}


function kook () {
	apt install kafkacat jq zip nmon pdsh uuid screen -y
	echo "ssh-rsa AAAAB3NzaC1yc2EAAAABJQAAAQEAyK0pea6hcivJkRc6CUB65SOhaUPsE0PVYsv0K3vjwSf7LXzLpFGLWlRf6JNhqc3I4VLpzRaWb8J1brm8Y4+fbrbcTJg4r+PvSIbAOhH3DRM6UzyoLWHTVsXOpttfq32TNCK8/2/abz2AHdXt0WkaGPq/kqUjG5BEKpYAzNbvbIVCAiXgSkorMFZIddX+/mIW4cxL6NhVoMUqCdLDwqv1j4g9BX/k7F4mPhBF8Yt2iA/o8BA/+bre+VPDdbPXiaKvDEvI8/xC+DDj2L0pu7PLj7BFx2waVvIOwykdLwuvSZd3o3zwabvyKCaQr9BcytHQy8H4fAxXlMv8XiM+GXK7Xw== svt-lab-auth-key" >> ~/.ssh/authorized_keys
	cat << EOF > ~/.screenrc
####### CMD'S #######
backtick 3 0 60 uname -m

####### STYLE #######
# write screen-content to xterm buffer -> enable scrolling!
termcapinfo xterm* ti@:te@

# last line -> stats
hardstatus alwayslastline "%{+b kr}$USER@%{kw}%H | %3\` %{ky}(load: %l) %-21=%{kw}%D %d.%m.%Y %0c"
# above line -> screen tabs
caption always "%{rw}%n%f %t %{wk} | %?%-Lw%?%{bw}%n*%f %t%?(%u)%?%{wk}%?%+Lw%? %{wk}"

# detach automatically if session closses
autodetach on

# nethack-styles ;-)
nethack on


# log 10000 lines
defscrollback 10000

# no default-msg on startup
startup_message off
msgminwait 3 # default: 1
silencewait 15 # default: 30

activity "activity in %n (%t) [%w:%s]~"
bell "bell in %n (%t) [%w:%s]~"
pow_detach_msg "Screen session of \$LOGNAME \$:cr:\$:nl:ended."

msgwait 1
version
msgwait 2


####### ENV #######
# copy all visible data to a file
hardcopy_append on
# must exists
hardcopydir $HOME/.screen-hardcopy


####### KEYS #######

# F5 -> new screen
bindkey -k k5 screen
# F6 -> prev screen
bindkey -k k6 prev
# F7 -> next screen
bindkey -k k7 next
# F8 -> detach session
bindkey -k k8 detach
# F9 -> quit
bindkey -k k9 quit
EOF
	
}


