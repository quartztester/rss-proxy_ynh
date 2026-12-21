#!/bin/bash

#=================================================
# COMMON VARIABLES AND CUSTOM HELPERS
#=================================================

# Angular index.html ships a hardcoded <base href="/"> the subpath rewrite targets
# ynh_app_setting_set does not export, so export for the nginx templating below
compute_base_href() {
	if [ "${path:-/}" = "/" ]; then
		export base_href="/"
	else
		export base_href="$path/"
	fi
	ynh_app_setting_set --key=base_href --value="$base_href"
}
