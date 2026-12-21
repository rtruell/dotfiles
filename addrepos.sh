#!/usr/bin/env bash

# some functions to save duplicating (or worse) code
function add_webmin {
  # add the repository for Webmin to 'apt'
  curl -o webmin-setup-repo.sh https://raw.githubusercontent.com/webmin/webmin/master/webmin-setup-repo.sh
  sudo sh webmin-setup-repo.sh
  print_result "${?}" "Added the Webmin repository to 'apt'"
}

function add_sublime {
  # add the repository for Sublime Text/Merge to 'apt'
  sudo "${HOME}"/bin/add-apt-key https://download.sublimetext.com/sublimehq-pub.gpg sublimehq "deb https://download.sublimetext.com/ apt/stable/"
  print_result "${?}" "Added the Sublime Text/Merge repository to 'apt'"
}

function add_bcompare {
  # add the repository for Beyond Compare to 'apt'
  sudo "${HOME}"/bin/add-apt-key https://www.scootersoftware.com/RPM-GPG-KEY-scootersoftware bcompare "deb https://www.scootersoftware.com/ bcompare4 non-free"
  print_result "${?}" "Added the Beyond Compare repository to 'apt'"
}

# I'm not using 'docker' anymore, but I'm keeping the repo info for it just in
# case I want/need it in the future
function add_docker {
  # add the repository for Docker to 'apt'
  sudo "${HOME}"/bin/add-apt-key https://download.docker.com/linux/debian/gpg docker "deb [arch=$(dpkg --print-architecture)] https://download.docker.com/linux/debian $(lsb_release -cs) stable"
  print_result "${?}" "Added the Docker repository to 'apt'"
}

# I'm not using 'PHP 8' anymore, but I'm keeping the repo info for it just in
# case I want/need it in the future
function add_php8 {
  # add the repository for PHP 8 to 'apt'
  sudo "${HOME}"/bin/add-apt-key https://packages.sury.org/php/apt.gpg php8 "deb https://packages.sury.org/php/ $(lsb_release -cs) main"
  print_result "${?}" "Added the PHP 8 repository to 'apt'"
}

function add_owncloud_server {
  # add the repository for ownCloud server to 'apt'
  sudo "${HOME}"/bin/add-apt-key https://download.opensuse.org/repositories/isv:ownCloud:server:10/Debian_11/Release.key ocserver "deb https://download.opensuse.org/repositories/isv:/ownCloud:/server:/10/Debian_11/ /"
  print_result "${?}" "Added the ownCloud server repository to 'apt'"
}

function add_owncloud_client {
  # add the repository for ownCloud client to 'apt'
  sudo "${HOME}"/bin/add-apt-key https://download.owncloud.com/desktop/ownCloud/stable/latest/linux/Debian_11/Release.key occlient "deb https://download.owncloud.com/desktop/ownCloud/stable/latest/linux/Debian_11/ /"
  print_result "${?}" "Added the ownCloud client repository to 'apt'"
}

# curl is needed to install the webmin repository, so install it if necessary
apt_package_installer "curl"

# discovered when installing from the Debian 11.2.0 DVD that the installer
# didn't comment out all of the installation media lines in
# '/etc/apt/sources.list', causing a problem when doing an 'apt update', so the
# media lines are commented out here, even if they're already commented
# out...more "#"'s don't hurt, but less do :-)  as well, I want access to the
# packages in the 'contrib' and 'non-free' repositories, so I add them to the
# repository lines here as well
sudo mv /etc/apt/sources.list /etc/apt/sources.list.orig  # back up 'sources.list', just in case
print_result "${?}" "Backed up '/etc/apt/sources.list'"
while read -r repoline; do  # read in /etc/apt/sources.list.orig one line at a time
  if [[ ${repoline} == *"cdrom:"* ]]; then  # if it's a line for the installation media, comment it out, even if it's already commented out
    repoline="#"${repoline}
  fi
  if [[ ${repoline} == "deb"* ]]; then  # if it's a line for one of the repositories
    if [[ ${repoline} != *"contrib"* ]]; then  # if 'contrib' isn't there, add it
      repoline+=" contrib"
    fi
    if [[ ${repoline} != *"non-free"* ]]; then  # if 'non-free' isn't there, add it
      repoline+=" non-free"
    fi
  fi
  printf '%s\n' "${repoline}" | sudo tee -a /etc/apt/sources.list >/dev/null  # print the (possibly updated) line to a new '/etc/apt/sources.list'
done < /etc/apt/sources.list.orig
print_result "${?}" "Updated '/etc/apt/sources.list' with the 'contrib' and 'non-free' repositories, and commented out the installation media lines"

# add software repositories to 'apt' based on the computer name
case "${computername,,}" in
  nas*) add_webmin; add_sublime; add_bcompare ;;
  rpi*) add_webmin; add_sublime ;;
  *) add_webmin; add_sublime; add_bcompare ;;
esac

# update apt to pick up the new repositories, and then do an upgrade, just in
# case.  one of the times this script was run caused a problem I've never had
# before...a program prevented 'apt' from locking a directory, which
# prevented 'apt' from updating the source file lists, which would have caused
# this script to fail when trying to install programs from the just-added
# repositories.  so, had to implement a check to make sure 'apt' could update
# itself before continuing on.  and while I was at it, figured I'd better put in
# a check for the 'apt upgrade' as well
retcode=1  # set the return code to 'failed' to start trying to update 'apt'
while [[ "${retcode}" != 0 ]]; do  # keep trying as long as the last try failed
  sudo apt update  # try to update
  retcode="${?}"  # preserve the return code
  if [[ "${retcode}" != 0 ]]; then sleep 5; fi  # if the update failed, wait 5 seconds before trying again
done
print_result "${retcode}" "apt updated"  # finally...a successful update!!
retcode=1  # now do the same thing trying to upgrade the packages
while [[ "${retcode}" != 0 ]]; do
  sudo apt upgrade
  retcode="${?}"
  if [[ "${retcode}" != 0 ]]; then sleep 5; fi
done
print_result "${retcode}" "apt upgraded"
