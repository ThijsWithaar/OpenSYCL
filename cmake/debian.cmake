# Allows installing of packages during configuration
# Only runs on systems where /etc/debian_version exists
#
# Example:
# 	debian_add_package(libboost-dev libeigen3-dev)
#	find_package(Boost QUIET REQUIRED COMPONENTS program_options)


function(is_debian ret)
	if(EXISTS /etc/debian_version)
		set(${ret} TRUE PARENT_SCOPE)
	else()
		set(${ret} FALSE PARENT_SCOPE)
	endif()
endfunction(is_debian)

set_property(GLOBAL PROPERTY debian_packages)

function(debian_add_package)
	# Keep a list of all build-dependencies for the project
	get_property(tmp GLOBAL PROPERTY debian_packages)
	list(APPEND tmp ${ARGN})
	list(REMOVE_DUPLICATES tmp)
	list(SORT tmp)
	set_property(GLOBAL PROPERTY debian_packages "${tmp}")

	is_debian(isdeb)
	if(isdeb)
		set(packages_to_install)
		foreach(name ${ARGN})
			execute_process(COMMAND "dpkg" "-s" "${name}" OUTPUT_FILE /dev/null ERROR_FILE /dev/null RESULT_VARIABLE ret)
			if(NOT ret EQUAL "0")
				list(APPEND packages_to_install ${name})
			endif()
		endforeach()
		if(packages_to_install)
			message("debian_add_package: Installing ${packages_to_install}")
			execute_process(COMMAND "sudo" "-A" "apt" "install" "-y" "-qq" ${packages_to_install}
				RESULT_VARIABLE result)
			if(NOT result STREQUAL "0")
				message(FATAL_ERROR "Failed to install Debian packages: ${packages_to_install} (${result})")
			endif()
		endif()
	endif()
endfunction(debian_add_package)
