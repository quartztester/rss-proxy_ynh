#!/bin/bash

#=================================================
# COMMON VARIABLES AND CUSTOM HELPERS
#=================================================

# Docker layer digests of damoeb/rss-proxy:2.1.1, upstream publishes no tarball
JAR_LAYER="2f5211d057d9ee971a6b037ff9a4c873dad11c22dda8692fc02e269bb4bd8806"
PUBLIC_LAYER="c5771cbb584ee8c7ebbb3b061e5de9e318426bd3a83d6c053d720ebd94a243d6"

fetch_docker_layer() {
	local digest="$1" file="$2" token
	if [ ! -f "/var/cache/$app/$file" ] || ! echo "$digest  /var/cache/$app/$file" | sha256sum --check --status; then
		token="$(curl -s "https://auth.docker.io/token?service=registry.docker.io&scope=repository:damoeb/rss-proxy:pull" | jq -r .token)"
		curl -sL -H "Authorization: Bearer $token" \
			-o "/var/cache/$app/$file" \
			"https://registry-1.docker.io/v2/damoeb/rss-proxy/blobs/sha256:$digest"
		echo "$digest  /var/cache/$app/$file" | sha256sum --check
	fi
}

deploy_artifacts() {
	ynh_app_setting_set_default --key=fetched_jar_layer --value=""

	if [ "$fetched_jar_layer" != "$JAR_LAYER" ] || [ ! -f "$install_dir/app.jar" ]; then
		mkdir -p "/var/cache/$app"
		fetch_docker_layer "$JAR_LAYER" "app-layer.tar.gz"
		fetch_docker_layer "$PUBLIC_LAYER" "public-layer.tar.gz"
		tar -xzf "/var/cache/$app/app-layer.tar.gz" -C "$install_dir" --strip-components=2 usr/feedless/app.jar
		rm -rf "$install_dir/public"
		mkdir -p "$install_dir/public"
		tar -xzf "/var/cache/$app/public-layer.tar.gz" -C "$install_dir/public" --strip-components=3 usr/feedless/public
		chown -R "$app:www-data" "$install_dir"
		ynh_app_setting_set --key=fetched_jar_layer --value="$JAR_LAYER"
	fi
}

# Angular index.html ships a hardcoded <base href="/"> the subpath rewrite targets
# ynh_app_setting_set does not export, so export for the nginx/env templating below
compute_base_href() {
	if [ "${path:-/}" = "/" ]; then
		export base_href="/"
	else
		export base_href="$path/"
	fi
	ynh_app_setting_set --key=base_href --value="$base_href"
}
