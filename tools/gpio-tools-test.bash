#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# SPDX-FileCopyrightText: 2017-2021 Bartosz Golaszewski <bartekgola@gmail.com>
# SPDX-FileCopyrightText: 2022 Kent Gibson <warthog618@gmail.com>
# SPDX-FileCopyrightText: 2023 Bartosz Golaszewski <bartosz.golaszewski@linaro.org>

#
# gpiodetect test cases
#

test_gpiodetect_all_chips() {
	gpiosim_chip sim0 num_lines=4
	gpiosim_chip sim1 num_lines=8
	gpiosim_chip sim2 num_lines=16

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}
	local sim1=${GPIOSIM_CHIP_NAME[sim1]}
	local sim2=${GPIOSIM_CHIP_NAME[sim2]}
	local sim0dev=${GPIOSIM_DEV_NAME[sim0]}
	local sim1dev=${GPIOSIM_DEV_NAME[sim1]}
	local sim2dev=${GPIOSIM_DEV_NAME[sim2]}

	run_prog gpiodetect

	output_regex_match "$sim0 \[${sim0dev}[-:]node0\] \(4 lines\)"
	output_regex_match "$sim1 \[${sim1dev}[-:]node0\] \(8 lines\)"
	output_regex_match "$sim2 \[${sim2dev}[-:]node0\] \(16 lines\)"
	status_is 0

	# ignoring symlinks
	local initial_output=$output
	gpiosim_chip_symlink sim1 /dev

	run_prog gpiodetect

	output_is "$initial_output"
	status_is 0
}

test_gpiodetect_a_chip() {
	gpiosim_chip sim0 num_lines=4
	gpiosim_chip sim1 num_lines=8
	gpiosim_chip sim2 num_lines=16

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}
	local sim1=${GPIOSIM_CHIP_NAME[sim1]}
	local sim2=${GPIOSIM_CHIP_NAME[sim2]}
	local sim0dev=${GPIOSIM_DEV_NAME[sim0]}
	local sim1dev=${GPIOSIM_DEV_NAME[sim1]}
	local sim2dev=${GPIOSIM_DEV_NAME[sim2]}

	# by name
	run_prog gpiodetect "$sim0"

	output_regex_match "$sim0 \[${sim0dev}[-:]node0\] \(4 lines\)"
	num_lines_is 1
	status_is 0

	# by path
	run_prog gpiodetect "${GPIOSIM_CHIP_PATH[sim1]}"

	output_regex_match "$sim1 \[${sim1dev}[-:]node0\] \(8 lines\)"
	num_lines_is 1
	status_is 0

	# by number
	run_prog gpiodetect "$(gpiosim_chip_number sim2)"

	output_regex_match "$sim2 \[${sim2dev}[-:]node0\] \(16 lines\)"
	num_lines_is 1
	status_is 0

	# by symlink
	gpiosim_chip_symlink sim2 .
	run_prog gpiodetect "$GPIOSIM_CHIP_LINK"

	output_regex_match "$sim2 \[${sim2dev}[-:]node0\] \(16 lines\)"
	num_lines_is 1
	status_is 0
}

test_gpiodetect_multiple_chips() {
	gpiosim_chip sim0 num_lines=4
	gpiosim_chip sim1 num_lines=8
	gpiosim_chip sim2 num_lines=16

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}
	local sim1=${GPIOSIM_CHIP_NAME[sim1]}
	local sim2=${GPIOSIM_CHIP_NAME[sim2]}
	local sim0dev=${GPIOSIM_DEV_NAME[sim0]}
	local sim1dev=${GPIOSIM_DEV_NAME[sim1]}
	local sim2dev=${GPIOSIM_DEV_NAME[sim2]}

	run_prog gpiodetect "$sim0" "$sim1" "$sim2"

	output_regex_match "$sim0 \[${sim0dev}[-:]node0\] \(4 lines\)"
	output_regex_match "$sim1 \[${sim1dev}[-:]node0\] \(8 lines\)"
	output_regex_match "$sim2 \[${sim2dev}[-:]node0\] \(16 lines\)"
	num_lines_is 3
	status_is 0
}

test_gpiodetect_with_nonexistent_chip() {
	run_prog gpiodetect nonexistent-chip

	status_is 1
	output_regex_match \
".*cannot find GPIO chip character device 'nonexistent-chip'"
}

test_gpiodetect_with_stdout_write_error() {
	gpiosim_chip sim0 num_lines=4

	output=$(timeout 10s gpiodetect "${GPIOSIM_CHIP_NAME[sim0]}" 2>&1 >/dev/full)
	status=$?

	output_regex_match ".*error writing to stdout: No space left on device"
	status_is 1

	output=$(timeout 10s gpiodetect "${GPIOSIM_CHIP_NAME[sim0]}" 2>&1 >&-)
	status=$?

	output_regex_match ".*error writing to stdout: Bad file descriptor"
	status_is 1
}

#
# gpioinfo test cases
#

test_gpioinfo_all_chips() {
	gpiosim_chip sim0 num_lines=4
	gpiosim_chip sim1 num_lines=8

	run_prog gpioinfo

	output_contains_line "${GPIOSIM_CHIP_NAME[sim0]} - 4 lines:"
	output_contains_line "${GPIOSIM_CHIP_NAME[sim1]} - 8 lines:"
	output_regex_match "\\s+line\\s+0:\\s+unnamed\\s+input"
	output_regex_match "\\s+line\\s+7:\\s+unnamed\\s+input"
	status_is 0

	# ignoring symlinks
	local initial_output=$output
	gpiosim_chip_symlink sim1 /dev

	run_prog gpioinfo

	output_is "$initial_output"
	status_is 0
}

test_gpioinfo_all_chips_with_some_used_lines() {
	gpiosim_chip sim0 num_lines=4 line_name=1:foo line_name=2:bar
	gpiosim_chip sim1 num_lines=8 line_name=3:baz line_name=4:xyz

	dut_run gpioset --banner --active-low foo=1 baz=0

	run_prog gpioinfo

	output_contains_line "${GPIOSIM_CHIP_NAME[sim0]} - 4 lines:"
	output_contains_line "${GPIOSIM_CHIP_NAME[sim1]} - 8 lines:"
	output_regex_match "\\s+line\\s+0:\\s+unnamed\\s+input"
	output_regex_match \
"\\s+line\\s+1:\\s+\"foo\"\\s+output active-low consumer=\"gpioset\""
	output_regex_match \
"\\s+line\\s+3:\\s+\"baz\"\\s+output active-low consumer=\"gpioset\""
	status_is 0
}

test_gpioinfo_a_chip() {
	gpiosim_chip sim0 num_lines=8
	gpiosim_chip sim1 num_lines=4

	local sim1=${GPIOSIM_CHIP_NAME[sim1]}

	# by name
	run_prog gpioinfo --chip "$sim1"

	output_contains_line "$sim1 - 4 lines:"
	output_regex_match "\\s+line\\s+0:\\s+unnamed\\s+input"
	output_regex_match "\\s+line\\s+1:\\s+unnamed\\s+input"
	output_regex_match "\\s+line\\s+2:\\s+unnamed\\s+input"
	output_regex_match "\\s+line\\s+3:\\s+unnamed\\s+input"
	num_lines_is 5
	status_is 0

	# by path
	run_prog gpioinfo --chip "$sim1"

	output_contains_line "$sim1 - 4 lines:"
	output_regex_match "\\s+line\\s+0:\\s+unnamed\\s+input"
	output_regex_match "\\s+line\\s+1:\\s+unnamed\\s+input"
	output_regex_match "\\s+line\\s+2:\\s+unnamed\\s+input"
	output_regex_match "\\s+line\\s+3:\\s+unnamed\\s+input"
	num_lines_is 5
	status_is 0

	# by number
	run_prog gpioinfo --chip "$sim1"

	output_contains_line "$sim1 - 4 lines:"
	output_regex_match "\\s+line\\s+0:\\s+unnamed\\s+input"
	output_regex_match "\\s+line\\s+1:\\s+unnamed\\s+input"
	output_regex_match "\\s+line\\s+2:\\s+unnamed\\s+input"
	output_regex_match "\\s+line\\s+3:\\s+unnamed\\s+input"
	num_lines_is 5
	status_is 0

	# by symlink
	gpiosim_chip_symlink sim1 .
	run_prog gpioinfo --chip "$GPIOSIM_CHIP_LINK"

	output_contains_line "$sim1 - 4 lines:"
	output_regex_match "\\s+line\\s+0:\\s+unnamed\\s+input"
	output_regex_match "\\s+line\\s+1:\\s+unnamed\\s+input"
	output_regex_match "\\s+line\\s+2:\\s+unnamed\\s+input"
	output_regex_match "\\s+line\\s+3:\\s+unnamed\\s+input"
	num_lines_is 5
	status_is 0
}

test_gpioinfo_a_line() {
	gpiosim_chip sim0 num_lines=8 line_name=5:bar
	gpiosim_chip sim1 num_lines=4 line_name=2:bar

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}
	local sim1=${GPIOSIM_CHIP_NAME[sim1]}

	# by offset
	run_prog gpioinfo --chip "$sim1" 2

	output_regex_match "$sim1 2\\s+\"bar\"\\s+input"
	num_lines_is 1
	status_is 0

	# by name
	run_prog gpioinfo bar

	output_regex_match "$sim0 5\\s+\"bar\"\\s+input"
	num_lines_is 1
	status_is 0

	# by chip and name
	run_prog gpioinfo --chip "$sim1" 2

	output_regex_match "$sim1 2\\s+\"bar\"\\s+input"
	num_lines_is 1
	status_is 0

	# unquoted
	run_prog gpioinfo --unquoted --chip "$sim1" 2

	output_regex_match "$sim1 2\\s+bar\\s+input"
	num_lines_is 1
	status_is 0

}

test_gpioinfo_first_matching_named_line() {
	gpiosim_chip sim0 num_lines=4 line_name=1:foo line_name=2:bar \
				      line_name=3:foobar
	gpiosim_chip sim1 num_lines=8 line_name=0:baz line_name=2:foobar \
				      line_name=4:xyz line_name=7:foobar
	gpiosim_chip sim2 num_lines=16

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioinfo foobar

	output_regex_match "$sim0 3\\s+\"foobar\"\\s+input"
	num_lines_is 1
	status_is 0
}

test_gpioinfo_multiple_lines() {
	gpiosim_chip sim0 num_lines=8 line_name=5:bar
	gpiosim_chip sim1 num_lines=4 line_name=2:baz

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}
	local sim1=${GPIOSIM_CHIP_NAME[sim1]}

	# by offset
	run_prog gpioinfo --chip "$sim1" 1 2

	output_regex_match "$sim1 1\\s+unnamed\\s+input"
	output_regex_match "$sim1 2\\s+\"baz\"\\s+input"
	num_lines_is 2
	status_is 0

	# by name
	run_prog gpioinfo bar baz

	output_regex_match "$sim0 5\\s+\"bar\"\\s+input"
	output_regex_match "$sim1 2\\s+\"baz\"\\s+input"
	num_lines_is 2
	status_is 0

	# by name and offset
	run_prog gpioinfo --chip "$sim0" bar 3

	output_regex_match "$sim0 5\\s+\"bar\"\\s+input"
	output_regex_match "$sim0 3\\s+unnamed\\s+input"
	num_lines_is 2
	status_is 0
}

test_gpioinfo_line_attribute_menagerie() {
	gpiosim_chip sim0 num_lines=4 line_name=1:foo
	gpiosim_chip sim1 num_lines=8 line_name=3:baz

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}
	local sim1=${GPIOSIM_CHIP_NAME[sim1]}

	dut_run gpioset --banner --active-low --bias=pull-up --drive=open-source foo=1 baz=0

	run_prog gpioinfo foo baz

	output_regex_match \
"$sim0 1\\s+\"foo\"\\s+output active-low drive=open-source bias=pull-up consumer=\"gpioset\""
	output_regex_match \
"$sim1 3\\s+\"baz\"\\s+output active-low drive=open-source bias=pull-up consumer=\"gpioset\""
	num_lines_is 2
	status_is 0

	dut_kill
	dut_wait

	dut_run gpioset --banner --bias=pull-down --drive=open-drain foo=1 baz=0

	run_prog gpioinfo foo baz

	output_regex_match \
"$sim0 1\\s+\"foo\"\\s+output drive=open-drain bias=pull-down consumer=\"gpioset\""
	output_regex_match \
"$sim1 3\\s+\"baz\"\\s+output drive=open-drain bias=pull-down consumer=\"gpioset\""
	num_lines_is 2
	status_is 0

	dut_kill
	dut_wait

	dut_run gpiomon --banner --bias=disabled --utc -p 10ms foo baz

	run_prog gpioinfo foo baz

	output_regex_match \
"$sim0 1\\s+\"foo\"\\s+input bias=disabled edges=both event-clock=realtime debounce-period=10ms consumer=\"gpiomon\""
	output_regex_match \
"$sim1 3\\s+\"baz\"\\s+input bias=disabled edges=both event-clock=realtime debounce-period=10ms consumer=\"gpiomon\""
	num_lines_is 2
	status_is 0

	dut_kill
	dut_wait

	dut_run gpiomon --banner --edges=rising --localtime foo baz

	run_prog gpioinfo foo baz

	output_regex_match \
"$sim0 1\\s+\"foo\"\\s+input edges=rising event-clock=realtime consumer=\"gpiomon\""
	output_regex_match \
"$sim1 3\\s+\"baz\"\\s+input edges=rising event-clock=realtime consumer=\"gpiomon\""
	num_lines_is 2
	status_is 0

	dut_kill
	dut_wait

	dut_run gpiomon --banner --edges=falling foo baz

	run_prog gpioinfo foo baz

	output_regex_match \
"$sim0 1\\s+\"foo\"\\s+input edges=falling consumer=\"gpiomon\""
	output_regex_match \
"$sim1 3\\s+\"baz\"\\s+input edges=falling consumer=\"gpiomon\""
	num_lines_is 2
	status_is 0
}

test_gpioinfo_with_same_line_twice() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	# by offset
	run_prog gpioinfo --chip "$sim0" 1 1

	output_regex_match "$sim0 1\\s+\"foo\"\\s+input"
	output_regex_match ".*lines '1' and '1' are the same line"
	num_lines_is 2
	status_is 1

	# by name
	run_prog gpioinfo foo foo

	output_regex_match "$sim0 1\\s+\"foo\"\\s+input"
	output_regex_match ".*lines 'foo' and 'foo' are the same line"
	num_lines_is 2
	status_is 1

	# by name and offset
	run_prog gpioinfo --chip "$sim0" foo 1

	output_regex_match "$sim0 1\\s+\"foo\"\\s+input"
	output_regex_match ".*lines 'foo' and '1' are the same line"
	num_lines_is 2
	status_is 1
}

test_gpioinfo_all_lines_matching_name() {
	gpiosim_chip sim0 num_lines=4 line_name=1:foo line_name=2:bar \
				      line_name=3:foobar
	gpiosim_chip sim1 num_lines=8 line_name=0:baz line_name=2:foobar \
				      line_name=4:xyz line_name=7:foobar
	gpiosim_chip sim2 num_lines=16

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}
	local sim1=${GPIOSIM_CHIP_NAME[sim1]}

	run_prog gpioinfo --strict foobar

	output_regex_match "$sim0 3\\s+\"foobar\"\\s+input"
	output_regex_match "$sim1 2\\s+\"foobar\"\\s+input"
	output_regex_match "$sim1 7\\s+\"foobar\"\\s+input"
	num_lines_is 3
	status_is 1
}

test_gpioinfo_with_lines_strictly_by_name() {
	# not suggesting this setup makes any sense
	# - just test that we can deal with it
	gpiosim_chip sim0 num_lines=8 line_name=1:6 line_name=6:1

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	# first by offset (to show offsets match first)
	run_prog gpioinfo --chip "$sim0" 1 6

	output_regex_match "$sim0 1\\s+\"6\"\\s+input"
	output_regex_match "$sim0 6\\s+\"1\"\\s+input"
	num_lines_is 2
	status_is 0

	# then strictly by name
	run_prog gpioinfo --by-name --chip "$sim0" 1

	output_regex_match "$sim0 6\\s+\"1\"\\s+input"
	num_lines_is 1
	status_is 0
}

test_gpioinfo_with_nonexistent_chip() {
	run_prog gpioinfo --chip nonexistent-chip

	output_regex_match \
".*cannot find GPIO chip character device 'nonexistent-chip'"
	status_is 1
}

test_gpioinfo_with_nonexistent_line() {
	gpiosim_chip sim0 num_lines=8

	run_prog gpioinfo nonexistent-line

	output_regex_match ".*cannot find line 'nonexistent-line'"
	status_is 1

	run_prog gpioinfo --chip "${GPIOSIM_CHIP_NAME[sim0]}" nonexistent-line

	output_regex_match ".*cannot find line 'nonexistent-line'"
	status_is 1
}

test_gpioinfo_with_offset_out_of_range() {
	gpiosim_chip sim0 num_lines=4

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioinfo --chip "$sim0" 0 1 2 3 4 5

	output_regex_match "$sim0 0\\s+unnamed\\s+input"
	output_regex_match "$sim0 1\\s+unnamed\\s+input"
	output_regex_match "$sim0 2\\s+unnamed\\s+input"
	output_regex_match "$sim0 3\\s+unnamed\\s+input"
	output_regex_match ".*offset 4 is out of range on chip '$sim0'"
	output_regex_match ".*offset 5 is out of range on chip '$sim0'"
	num_lines_is 6
	status_is 1
}

test_gpioinfo_quoted_output_consistency() {
	gpiosim_chip sim0 num_lines=2 line_name=0:foo

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpioset --chip=$sim0 0=active 1=active

	run_prog gpioinfo --chip=$sim0

	status_is 0
	num_lines_is 3
	output_regex_match "line\\s+0:\\s+\"foo\"\\s+output\\s+consumer=\"gpioset\""
	output_regex_match "line\\s+1:\\s+unnamed\\s+output\\s+consumer=\"gpioset\""

	dut_kill
	dut_wait
}

test_gpioinfo_with_stdout_write_error() {
	gpiosim_chip sim0 num_lines=4

	output=$(timeout 10s gpioinfo --chip "${GPIOSIM_CHIP_NAME[sim0]}" 2>&1 >/dev/full)
	status=$?

	output_regex_match ".*error writing to stdout: No space left on device"
	status_is 1
}

#
# gpioget test cases
#

test_gpioget_by_name() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo

	gpiosim_set_pull sim0 1 pull-up

	run_prog gpioget foo

	output_is "\"foo\"=active"
	status_is 0

	run_prog gpioget --unquoted foo

	output_is "foo=active"
	status_is 0
}

test_gpioget_by_offset() {
	gpiosim_chip sim0 num_lines=8

	gpiosim_set_pull sim0 1 pull-up

	run_prog gpioget --chip "${GPIOSIM_CHIP_NAME[sim0]}" 1

	output_is "\"1\"=active"
	status_is 0

	run_prog gpioget --unquoted --chip "${GPIOSIM_CHIP_NAME[sim0]}" 1

	output_is "1=active"
	status_is 0
}

test_gpioget_by_symlink() {
	gpiosim_chip sim0 num_lines=8
	gpiosim_chip_symlink sim0 .

	gpiosim_set_pull sim0 1 pull-up

	run_prog gpioget --chip "$GPIOSIM_CHIP_LINK" 1

	output_is "\"1\"=active"
	status_is 0
}

test_gpioget_by_chip_and_name() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo
	gpiosim_chip sim1 num_lines=8 line_name=3:foo

	gpiosim_set_pull sim1 3 pull-up

	run_prog gpioget --chip "${GPIOSIM_CHIP_NAME[sim1]}" foo

	output_is "\"foo\"=active"
	status_is 0

	run_prog gpioget --unquoted --chip "${GPIOSIM_CHIP_NAME[sim1]}" foo

	output_is "foo=active"
	status_is 0
}

test_gpioget_first_matching_named_line() {
	gpiosim_chip sim0 num_lines=4 line_name=1:foo line_name=2:bar \
				      line_name=3:foobar line_name=7:foobar
	gpiosim_chip sim1 num_lines=8 line_name=0:baz line_name=2:foobar \
				      line_name=4:xyz
	gpiosim_chip sim2 num_lines=16

	gpiosim_set_pull sim0 3 pull-up

	run_prog gpioget foobar

	output_is "\"foobar\"=active"
	status_is 0
}

test_gpioget_multiple_lines() {
	gpiosim_chip sim0 num_lines=8

	gpiosim_set_pull sim0 2 pull-up
	gpiosim_set_pull sim0 3 pull-up
	gpiosim_set_pull sim0 5 pull-up
	gpiosim_set_pull sim0 7 pull-up

	run_prog gpioget --unquoted --chip "${GPIOSIM_CHIP_NAME[sim0]}" 0 1 2 3 4 5 6 7

	output_is \
"0=inactive 1=inactive 2=active 3=active 4=inactive 5=active 6=inactive 7=active"
	status_is 0
}

test_gpioget_multiple_lines_by_name_and_offset() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo line_name=6:bar
	gpiosim_chip sim1 num_lines=8 line_name=1:baz line_name=3:bar
	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	gpiosim_set_pull sim0 1 pull-up
	gpiosim_set_pull sim0 4 pull-up
	gpiosim_set_pull sim0 6 pull-up

	run_prog gpioget --chip "$sim0" 0 foo 4 bar

	output_is "\"0\"=inactive \"foo\"=active \"4\"=active \"bar\"=active"
	status_is 0
}

test_gpioget_multiple_lines_across_multiple_chips() {
	gpiosim_chip sim0 num_lines=4 line_name=1:foo line_name=2:bar
	gpiosim_chip sim1 num_lines=8 line_name=0:baz line_name=4:xyz

	gpiosim_set_pull sim0 1 pull-up
	gpiosim_set_pull sim1 4 pull-up

	run_prog gpioget baz bar foo xyz

	output_is "\"baz\"=inactive \"bar\"=inactive \"foo\"=active \"xyz\"=active"
	status_is 0
}

test_gpioget_with_numeric_values() {
	gpiosim_chip sim0 num_lines=8

	gpiosim_set_pull sim0 2 pull-up
	gpiosim_set_pull sim0 3 pull-up
	gpiosim_set_pull sim0 5 pull-up
	gpiosim_set_pull sim0 7 pull-up

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioget --numeric --chip "$sim0" 0 1 2 3 4 5 6 7

	output_is "0 0 1 1 0 1 0 1"
	status_is 0
}

test_gpioget_with_active_low() {
	gpiosim_chip sim0 num_lines=8

	gpiosim_set_pull sim0 2 pull-up
	gpiosim_set_pull sim0 3 pull-up
	gpiosim_set_pull sim0 5 pull-up
	gpiosim_set_pull sim0 7 pull-up

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioget --active-low --unquoted --chip "$sim0" 0 1 2 3 4 5 6 7

	output_is \
"0=active 1=active 2=inactive 3=inactive 4=active 5=inactive 6=active 7=inactive"
	status_is 0
}

test_gpioget_with_consumer() {
	gpiosim_chip sim0 num_lines=4 line_name=1:foo line_name=2:bar
	gpiosim_chip sim1 num_lines=8 line_name=3:baz line_name=4:xyz

	dut_run gpionotify --banner -F "%l %E %C" foo baz

	run_prog gpioget --consumer gpio-tools-tests foo baz
	status_is 0

	dut_read
	output_regex_match "foo requested gpio-tools-tests"
	output_regex_match "baz requested gpio-tools-tests"
}

test_gpioget_with_pull_up() {
	gpiosim_chip sim0 num_lines=8

	gpiosim_set_pull sim0 2 pull-up
	gpiosim_set_pull sim0 3 pull-up
	gpiosim_set_pull sim0 5 pull-up
	gpiosim_set_pull sim0 7 pull-up

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioget --bias=pull-up --unquoted --chip "$sim0" 0 1 2 3 4 5 6 7

	output_is \
"0=active 1=active 2=active 3=active 4=active 5=active 6=active 7=active"
	status_is 0
}

test_gpioget_with_pull_down() {
	gpiosim_chip sim0 num_lines=8

	gpiosim_set_pull sim0 2 pull-up
	gpiosim_set_pull sim0 3 pull-up
	gpiosim_set_pull sim0 5 pull-up
	gpiosim_set_pull sim0 7 pull-up

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioget --bias=pull-down --unquoted --chip "$sim0" 0 1 2 3 4 5 6 7

	output_is \
"0=inactive 1=inactive 2=inactive 3=inactive 4=inactive 5=inactive 6=inactive 7=inactive"
	status_is 0
}

test_gpioget_with_direction_as_is() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	# flip to output
	run_prog gpioset -t0 foo=1

	status_is 0

	run_prog gpioinfo foo
	output_regex_match "$sim0 1\\s+\"foo\"\\s+output"
	status_is 0

	run_prog gpioget --as-is foo
	# note gpio-sim reverts line to its pull when released
	output_is "\"foo\"=inactive"
	status_is 0

	run_prog gpioinfo foo
	output_regex_match "$sim0 1\\s+\"foo\"\\s+output"
	status_is 0

	# whereas the default behaviour forces to input
	run_prog gpioget foo
	# note gpio-sim reverts line to its pull when released
	# (defaults to pull-down)
	output_is "\"foo\"=inactive"
	status_is 0

	run_prog gpioinfo foo
	output_regex_match "$sim0 1\\s+\"foo\"\\s+input"
	status_is 0
}

test_gpioget_with_hold_period() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo

	# only test parsing - testing the hold-period itself is tricky
	run_prog gpioget --hold-period=100ms foo
	output_is "\"foo\"=inactive"
	status_is 0
}

test_gpioget_with_hold_period_on_multiple_chips() {
	gpiosim_chip sim0 num_lines=4 line_name=1:foo
	gpiosim_chip sim1 num_lines=4 line_name=2:bar

	# lines on all chips must be held at the same time
	dut_run_redirect gpioget --hold-period=1s foo bar

	run_prog gpioinfo foo bar

	output_regex_match ".*\"foo\"\\s+input consumer=\"gpioget\".*"
	output_regex_match ".*\"bar\"\\s+input consumer=\"gpioget\".*"
	status_is 0

	dut_wait
	dut_read_redirect

	output_is "\"foo\"=inactive \"bar\"=inactive"
	status_is 0
}

test_gpioget_with_strict_named_line_check() {
	gpiosim_chip sim0 num_lines=4 line_name=1:foo line_name=2:bar \
				      line_name=3:foobar
	gpiosim_chip sim1 num_lines=8 line_name=0:baz line_name=2:foobar \
				      line_name=4:xyz line_name=7:foobar
	gpiosim_chip sim2 num_lines=16

	run_prog gpioget --strict foobar

	output_regex_match ".*line 'foobar' is not unique"
	status_is 1
}

test_gpioget_with_lines_by_offset() {
	# not suggesting this setup makes any sense
	# - just test that we can deal with it
	gpiosim_chip sim0 num_lines=8 line_name=1:6 line_name=6:1

	gpiosim_set_pull sim0 1 pull-up
	gpiosim_set_pull sim0 6 pull-down

	run_prog gpioget --chip "${GPIOSIM_CHIP_NAME[sim0]}" 1 6

	output_is "\"1\"=active \"6\"=inactive"
	status_is 0

	run_prog gpioget --unquoted --chip "${GPIOSIM_CHIP_NAME[sim0]}" 1 6

	output_is "1=active 6=inactive"
	status_is 0
}

test_gpioget_with_lines_strictly_by_name() {
	# not suggesting this setup makes any sense
	# - just test that we can deal with it
	gpiosim_chip sim0 num_lines=8 line_name=1:6 line_name=6:1

	gpiosim_set_pull sim0 1 pull-up
	gpiosim_set_pull sim0 6 pull-down

	run_prog gpioget --by-name --chip "${GPIOSIM_CHIP_NAME[sim0]}" 1 6

	output_is "\"1\"=inactive \"6\"=active"
	status_is 0

	run_prog gpioget --by-name --unquoted --chip "${GPIOSIM_CHIP_NAME[sim0]}" 1 6

	output_is "1=inactive 6=active"
	status_is 0
}

test_gpioget_strict_with_offset_matching_own_name() {
	gpiosim_chip sim0 num_lines=8 line_name=3:3

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	gpiosim_set_pull sim0 3 pull-up

	# offset whose line is named the same is not a duplicate
	run_prog gpioget --strict --chip "$sim0" 3

	output_is "\"3\"=active"
	status_is 0

	# but an offset matching the name of another line is
	gpiosim_chip sim1 num_lines=8 line_name=3:5

	run_prog gpioget --strict --chip "${GPIOSIM_CHIP_NAME[sim1]}" 5

	output_regex_match ".*line '5' is not unique"
	status_is 1
}

test_gpioget_with_no_arguments() {
	run_prog gpioget

	output_regex_match ".*at least one GPIO line must be specified"
	status_is 1
}

test_gpioget_with_chip_but_no_line_specified() {
	gpiosim_chip sim0 num_lines=8

	run_prog gpioget --chip "${GPIOSIM_CHIP_NAME[sim0]}"

	output_regex_match ".*at least one GPIO line must be specified"
	status_is 1
}

test_gpioget_with_too_many_lines_on_chip() {
	gpiosim_chip sim0 num_lines=70

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	# shellcheck disable=SC2046
	run_prog gpioget --chip "$sim0" $(seq 0 64)

	output_regex_match ".*can only handle up to 64 lines per chip, got 65 on chip '$sim0'"
	status_is 1
}

test_gpioget_with_offset_out_of_range() {
	gpiosim_chip sim0 num_lines=4
	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioget --chip "$sim0" 0 1 2 3 4 5

	output_regex_match ".*offset 4 is out of range on chip '$sim0'"
	output_regex_match ".*offset 5 is out of range on chip '$sim0'"
	status_is 1
}

test_gpioget_with_nonexistent_line() {
	run_prog gpioget nonexistent-line

	output_regex_match ".*cannot find line 'nonexistent-line'"
	status_is 1
}

test_gpioget_with_same_line_twice() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo
	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	# by offset
	run_prog gpioget --chip "$sim0" 0 0

	output_regex_match ".*lines '0' and '0' are the same line"
	status_is 1

	# by name
	run_prog gpioget foo foo

	output_regex_match ".*lines 'foo' and 'foo' are the same line"
	status_is 1

	# by chip and name
	run_prog gpioget --chip "$sim0" foo foo

	output_regex_match ".*lines 'foo' and 'foo' are the same line"
	status_is 1

	# by name and offset
	run_prog gpioget --chip "$sim0" foo 1

	output_regex_match ".*lines 'foo' and '1' are the same line"
	status_is 1

	# by offset and name
	run_prog gpioget --chip "$sim0" 1 foo

	output_regex_match ".*lines '1' and 'foo' are the same line"
	status_is 1
}

test_gpioget_with_invalid_bias() {
	gpiosim_chip sim0 num_lines=8

	run_prog gpioget --bias=bad --chip "${GPIOSIM_CHIP_NAME[sim0]}" 0 1

	output_regex_match ".*invalid bias.*"
	status_is 1
}

test_gpioget_with_as_is_and_bias() {
	gpiosim_chip sim0 num_lines=8

	run_prog gpioget --as-is --bias=pull-up --chip "${GPIOSIM_CHIP_NAME[sim0]}" 0

	output_regex_match ".*can't combine as-is with bias"
	status_is 1
}

test_gpioget_with_invalid_hold_period() {
	gpiosim_chip sim0 num_lines=8

	run_prog gpioget --hold-period=bad --chip "${GPIOSIM_CHIP_NAME[sim0]}" 0

	output_regex_match ".*invalid period.*"
	status_is 1
}

test_gpioget_with_trailing_garbage_in_period() {
	gpiosim_chip sim0 num_lines=8

	# A period with trailing garbage after the unit suffix must be
	# rejected. "100msx" must not be silently parsed as "100ms".
	run_prog gpioget --hold-period=100msx --chip "${GPIOSIM_CHIP_NAME[sim0]}" 0

	output_regex_match ".*invalid period.*"
	status_is 1
}

test_gpioget_with_period_without_digits() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	# none of these must be taken for a period of 0
	for period in "" "ms" "us" "s" "m" " 5" "+5"
	do
		run_prog gpioget --hold-period "$period" --chip "$sim0" 0

		assertContains "$output" "invalid period: $period"
		status_is 1
	done
}

test_gpioget_with_malformed_offsets() {
	gpiosim_chip sim0 num_lines=8 line_name=2:foo

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	# none of these must be taken for an offset
	for id in "" " 2" "+2" "2 "
	do
		run_prog gpioget --chip "$sim0" "$id"

		assertContains "$output" "cannot find line '$id'"
		status_is 1
	done
}

test_gpioget_with_stdout_write_error() {
	gpiosim_chip sim0 num_lines=4

	output=$(timeout 10s gpioget --chip "${GPIOSIM_CHIP_NAME[sim0]}" 0 2>&1 >/dev/full)
	status=$?

	output_regex_match ".*error writing to stdout: No space left on device"
	status_is 1
}

#
# gpioset test cases
#

test_gpioset_by_name() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo

	dut_run gpioset --banner foo=1

	gpiosim_check_value sim0 1 1
}

test_gpioset_by_offset() {
	gpiosim_chip sim0 num_lines=8

	dut_run gpioset --banner --chip "${GPIOSIM_CHIP_NAME[sim0]}" 1=1

	gpiosim_check_value sim0 1 1
}

test_gpioset_by_symlink() {
	gpiosim_chip sim0 num_lines=8
	gpiosim_chip_symlink sim0 .

	dut_run gpioset --banner --chip "$GPIOSIM_CHIP_LINK" 1=1

	gpiosim_check_value sim0 1 1
}

test_gpioset_by_chip_and_name() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo
	gpiosim_chip sim1 num_lines=8 line_name=3:foo

	dut_run gpioset --banner --chip "${GPIOSIM_CHIP_NAME[sim1]}" foo=1

	gpiosim_check_value sim1 3 1
}

test_gpioset_first_matching_named_line() {
	gpiosim_chip sim0 num_lines=4 line_name=1:foo line_name=2:bar \
				      line_name=3:foobar
	gpiosim_chip sim1 num_lines=8 line_name=0:baz line_name=2:foobar \
				      line_name=4:xyz line_name=7:foobar
	gpiosim_chip sim2 num_lines=16

	dut_run gpioset --banner foobar=1

	gpiosim_check_value sim0 3 1
}

test_gpioset_multiple_lines() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpioset --banner --chip "$sim0" 0=0 1=0 2=1 3=1 4=1 5=1 6=0 7=1

	gpiosim_check_value sim0 0 0
	gpiosim_check_value sim0 1 0
	gpiosim_check_value sim0 2 1
	gpiosim_check_value sim0 3 1
	gpiosim_check_value sim0 4 1
	gpiosim_check_value sim0 5 1
	gpiosim_check_value sim0 6 0
	gpiosim_check_value sim0 7 1
}

test_gpioset_multiple_lines_by_name_and_offset() {
	gpiosim_chip sim0 num_lines=4 line_name=1:foo line_name=2:bar

	dut_run gpioset --banner --chip "${GPIOSIM_CHIP_NAME[sim0]}" 0=1 foo=1 bar=1 3=1

	gpiosim_check_value sim0 0 1
	gpiosim_check_value sim0 1 1
	gpiosim_check_value sim0 2 1
	gpiosim_check_value sim0 3 1
}


test_gpioset_multiple_lines_across_multiple_chips() {
	gpiosim_chip sim0 num_lines=4 line_name=1:foo line_name=2:bar
	gpiosim_chip sim1 num_lines=8 line_name=0:baz line_name=4:xyz

	dut_run gpioset --banner foo=1 bar=1 baz=1 xyz=1

	gpiosim_check_value sim0 1 1
	gpiosim_check_value sim0 2 1
	gpiosim_check_value sim1 0 1
	gpiosim_check_value sim1 4 1
}

test_gpioset_with_active_low() {
	gpiosim_chip sim0 num_lines=8
	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpioset --banner --active-low -c "$sim0" \
		0=0 1=0 2=1 3=1 4=1 5=1 6=0 7=1

	gpiosim_check_value sim0 0 1
	gpiosim_check_value sim0 1 1
	gpiosim_check_value sim0 2 0
	gpiosim_check_value sim0 3 0
	gpiosim_check_value sim0 4 0
	gpiosim_check_value sim0 5 0
	gpiosim_check_value sim0 6 1
	gpiosim_check_value sim0 7 0
}

test_gpioset_with_consumer() {
	gpiosim_chip sim0 num_lines=4 line_name=1:foo line_name=2:bar
	gpiosim_chip sim1 num_lines=8 line_name=3:baz line_name=4:xyz

	dut_run gpioset --banner --consumer gpio-tools-tests foo=1 baz=0

	run_prog gpioinfo

	output_regex_match "\\s+line\\s+0:\\s+unnamed\\s+input"
	output_regex_match \
"\\s+line\\s+1:\\s+\"foo\"\\s+output consumer=\"gpio-tools-tests\""
	output_regex_match \
"\\s+line\\s+3:\\s+\"baz\"\\s+output consumer=\"gpio-tools-tests\""
	status_is 0
}

test_gpioset_with_push_pull() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpioset --banner --drive=push-pull --chip "$sim0" \
		0=0 1=0 2=1 3=1 4=1 5=1 6=0 7=1

	gpiosim_check_value sim0 0 0
	gpiosim_check_value sim0 1 0
	gpiosim_check_value sim0 2 1
	gpiosim_check_value sim0 3 1
	gpiosim_check_value sim0 4 1
	gpiosim_check_value sim0 5 1
	gpiosim_check_value sim0 6 0
	gpiosim_check_value sim0 7 1
}

test_gpioset_with_open_drain() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	gpiosim_set_pull sim0 2 pull-up
	gpiosim_set_pull sim0 3 pull-up
	gpiosim_set_pull sim0 5 pull-up
	gpiosim_set_pull sim0 7 pull-up

	dut_run gpioset --banner --drive=open-drain --chip "$sim0" \
		0=0 1=0 2=1 3=1 4=1 5=1 6=0 7=1

	gpiosim_check_value sim0 0 0
	gpiosim_check_value sim0 1 0
	gpiosim_check_value sim0 2 1
	gpiosim_check_value sim0 3 1
	gpiosim_check_value sim0 4 0
	gpiosim_check_value sim0 5 1
	gpiosim_check_value sim0 6 0
	gpiosim_check_value sim0 7 1
}

test_gpioset_with_open_source() {
	gpiosim_chip sim0 num_lines=8

	gpiosim_set_pull sim0 2 pull-up
	gpiosim_set_pull sim0 3 pull-up
	gpiosim_set_pull sim0 5 pull-up
	gpiosim_set_pull sim0 7 pull-up

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpioset --banner --drive=open-source --chip "$sim0" \
		0=0 1=0 2=1 3=0 4=1 5=1 6=0 7=1

	gpiosim_check_value sim0 0 0
	gpiosim_check_value sim0 1 0
	gpiosim_check_value sim0 2 1
	gpiosim_check_value sim0 3 1
	gpiosim_check_value sim0 4 1
	gpiosim_check_value sim0 5 1
	gpiosim_check_value sim0 6 0
	gpiosim_check_value sim0 7 1
}

test_gpioset_with_pull_up() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpioset --banner --bias=pull-up --drive=open-drain \
		--chip "$sim0" 0=0 1=0 2=1 3=0 4=1 5=1 6=0 7=1

	gpiosim_check_value sim0 0 0
	gpiosim_check_value sim0 1 0
	gpiosim_check_value sim0 2 1
	gpiosim_check_value sim0 3 0
	gpiosim_check_value sim0 4 1
	gpiosim_check_value sim0 5 1
	gpiosim_check_value sim0 6 0
	gpiosim_check_value sim0 7 1
}

test_gpioset_with_pull_down() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpioset --banner --bias=pull-down --drive=open-source \
		--chip "$sim0" 0=0 1=0 2=1 3=0 4=1 5=1 6=0 7=1

	gpiosim_check_value sim0 0 0
	gpiosim_check_value sim0 1 0
	gpiosim_check_value sim0 2 1
	gpiosim_check_value sim0 3 0
	gpiosim_check_value sim0 4 1
	gpiosim_check_value sim0 5 1
	gpiosim_check_value sim0 6 0
	gpiosim_check_value sim0 7 1
}

test_gpioset_with_value_variants() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	gpiosim_set_pull sim0 0 pull-up
	gpiosim_set_pull sim0 1 pull-down
	gpiosim_set_pull sim0 2 pull-down
	gpiosim_set_pull sim0 3 pull-up
	gpiosim_set_pull sim0 4 pull-down
	gpiosim_set_pull sim0 5 pull-up
	gpiosim_set_pull sim0 6 pull-up
	gpiosim_set_pull sim0 7 pull-down

	dut_run gpioset --banner --chip "$sim0" 0=0 1=1 2=active \
		3=inactive 4=on 5=off 6=false 7=true

	gpiosim_check_value sim0 0 0
	gpiosim_check_value sim0 1 1
	gpiosim_check_value sim0 2 1
	gpiosim_check_value sim0 3 0
	gpiosim_check_value sim0 4 1
	gpiosim_check_value sim0 5 0
	gpiosim_check_value sim0 6 0
	gpiosim_check_value sim0 7 1
}

test_gpioset_with_hold_period() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	gpiosim_set_pull sim0 5 pull-up

	dut_run gpioset --banner --hold-period=1200ms -t0 --chip "$sim0" 0=1 5=0 7=1

	gpiosim_check_value sim0 0 1
	gpiosim_check_value sim0 5 0
	gpiosim_check_value sim0 7 1

	dut_wait

	status_is 0
}

test_gpioset_reject_invalid_period() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioset --hold-period=1000u --chip "$sim0" 0=1

	status_is 1
	output_regex_match "invalid period"
}

test_gpioset_interactive_exit() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpioset --interactive --chip "$sim0" 1=0 2=1 5=1 6=0 7=1

	gpiosim_check_value sim0 1 0
	gpiosim_check_value sim0 2 1
	gpiosim_check_value sim0 5 1
	gpiosim_check_value sim0 6 0
	gpiosim_check_value sim0 7 1

	dut_write "exit"
	dut_wait

	status_is 0
}

test_gpioset_interactive_end_of_input() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpioset --interactive --chip "$sim0" 1=1

	gpiosim_check_value sim0 1 1

	# close the write end of the pipe connected to gpioset's stdin
	exec {COPROC[1]}>&-
	dut_wait

	status_is 0
}

test_gpioset_interactive_blank_line() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo

	dut_run gpioset --interactive foo=1

	# clear the initial prompt
	dut_flush

	dut_write "   "
	dut_write "get"
	dut_read
	output_regex_match "\"foo\"=active"
	assertNotContains "unknown command" "$output"

	dut_write "exit"
	dut_wait

	status_is 0
}

test_gpioset_interactive_set_failure_keeps_values() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo line_name=4:bar

	dut_run gpioset --interactive foo=1 bar=0

	gpiosim_check_value sim0 1 1
	gpiosim_check_value sim0 4 0

	# clear the initial prompt
	dut_flush

	gpiosim_chip_disable sim0

	dut_write "set bar=1"
	dut_read
	output_regex_match "unable to set values"

	dut_write "toggle"
	dut_read
	output_regex_match "unable to set values"

	dut_write "get"
	dut_read
	output_regex_match "\"foo\"=active \"bar\"=inactive"
}

test_gpioset_interactive_help() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo line_name=4:bar \
				      line_name=7:baz

	dut_run gpioset --interactive foo=1 bar=0 baz=0

	gpiosim_check_value sim0 1 1
	gpiosim_check_value sim0 4 0
	gpiosim_check_value sim0 7 0

	dut_write "help"

	dut_read
	output_regex_match "COMMANDS:.*"
	output_regex_match ".*get \[line\]\.\.\..*"
	output_regex_match ".*set <line=value>\.\.\..*"
	output_regex_match ".*toggle \[line\]\.\.\..*"
	output_regex_match ".*sleep <period>.*"
}

test_gpioset_interactive_get() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo line_name=4:bar \
				      line_name=7:baz

	dut_run gpioset --interactive foo=1 bar=0 baz=0

	gpiosim_check_value sim0 1 1
	gpiosim_check_value sim0 4 0
	gpiosim_check_value sim0 7 0

	dut_write "get"

	dut_read
	output_regex_match "\"foo\"=active \"bar\"=inactive \"baz\"=inactive"

	dut_write "get bar"

	dut_read
	output_regex_match "\"bar\"=inactive"
}

test_gpioset_interactive_get_unquoted() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo line_name=4:bar \
				      line_name=7:baz

	dut_run gpioset --interactive --unquoted foo=1 bar=0 baz=0

	gpiosim_check_value sim0 1 1
	gpiosim_check_value sim0 4 0
	gpiosim_check_value sim0 7 0

	dut_write "get"

	dut_read
	output_regex_match "foo=active bar=inactive baz=inactive"

	dut_write "get bar"

	dut_read
	output_regex_match "bar=inactive"
}

test_gpioset_interactive_set() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo line_name=4:bar \
				      line_name=7:baz

	dut_run gpioset --interactive foo=1 bar=0 baz=0

	gpiosim_check_value sim0 1 1
	gpiosim_check_value sim0 4 0
	gpiosim_check_value sim0 7 0

	dut_write "set bar=active"

	gpiosim_check_value sim0 1 1
	gpiosim_check_value sim0 4 1
	gpiosim_check_value sim0 7 0
	dut_write "get"
	dut_read
	output_regex_match "\"foo\"=active \"bar\"=active \"baz\"=inactive"
}

test_gpioset_interactive_toggle() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo line_name=4:bar \
				      line_name=7:baz

	gpiosim_set_pull sim0 4 pull-up
	gpiosim_set_pull sim0 7 pull-up

	dut_run gpioset -i foo=1 bar=0 baz=0

	gpiosim_check_value sim0 1 1
	gpiosim_check_value sim0 4 0
	gpiosim_check_value sim0 7 0

	dut_write "toggle"

	gpiosim_check_value sim0 1 0
	gpiosim_check_value sim0 4 1
	gpiosim_check_value sim0 7 1
	dut_write "get"
	dut_read
	output_regex_match "\"foo\"=inactive\\s+\"bar\"=active\\s+\"baz\"=active\\s*"

	dut_write "toggle baz"

	gpiosim_check_value sim0 1 0
	gpiosim_check_value sim0 4 1
	gpiosim_check_value sim0 7 0
	dut_write "get"
	dut_read
	output_regex_match "\"foo\"=inactive\\s+\"bar\"=active\\s+\"baz\"=inactive\\s*"
}

test_gpioset_interactive_sleep() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo line_name=4:bar \
				      line_name=7:baz

	dut_run gpioset --interactive foo=1 bar=0 baz=0

	dut_write "sleep 500ms"
	dut_flush

	assert_fail dut_readable

	sleep 1

	# prompt, but not a full line...
	dut_readable
}

test_gpioset_interactive_sleep_with_long_period() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo

	dut_run gpioset --interactive foo=1

	# clear the initial prompt
	dut_flush

	# A period longer than INT_MAX microseconds (~36 minutes) must be
	# accepted, not overflow into a negative value and get rejected as an
	# invalid period.
	dut_write "sleep 40m"

	# give the tool a moment to either start sleeping (correct) or print an
	# error and re-prompt (the bug)
	sleep 1

	# nothing must be readable: the tool is sleeping, not reporting an error
	assert_fail dut_readable
}

test_gpioset_toggle_continuous() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo line_name=4:bar \
				      line_name=7:baz

	gpiosim_set_pull sim0 4 pull-up
	gpiosim_set_pull sim0 7 pull-up

	dut_run gpioset --banner --toggle 100ms foo=1 bar=0 baz=0

	gpiosim_check_value sim0 1 1
	gpiosim_check_value sim0 4 0
	gpiosim_check_value sim0 7 0

	gpiosim_wait_value sim0 1 0
	gpiosim_check_value sim0 4 1
	gpiosim_check_value sim0 7 1


	gpiosim_wait_value sim0 1 1
	gpiosim_check_value sim0 4 0
	gpiosim_check_value sim0 7 0

	gpiosim_wait_value sim0 1 0
	gpiosim_check_value sim0 4 1
	gpiosim_check_value sim0 7 1
}

test_gpioset_toggle_terminated() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo line_name=4:bar \
				      line_name=7:baz

	gpiosim_set_pull sim0 4 pull-up

	# hold-period to allow test to sample before gpioset exits
	dut_run gpioset --banner --toggle 1s,0 -p 600ms foo=1 bar=0 baz=1

	gpiosim_check_value sim0 1 1
	gpiosim_check_value sim0 4 0
	gpiosim_check_value sim0 7 1

	sleep 1

	gpiosim_check_value sim0 1 0
	gpiosim_check_value sim0 4 1
	gpiosim_check_value sim0 7 0

	dut_wait

	status_is 0

	# using --toggle 0 to exit
	# hold-period to allow test to sample before gpioset exits
	dut_run gpioset --banner -t0 -p 600ms foo=1 bar=0 baz=1

	gpiosim_check_value sim0 1 1
	gpiosim_check_value sim0 4 0
	gpiosim_check_value sim0 7 1

	dut_wait

	status_is 0
}

test_gpioset_with_invalid_toggle_period() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo line_name=4:bar \
				      line_name=7:baz

	run_prog gpioset --toggle 1ns foo=1 bar=0 baz=0

	output_regex_match ".*invalid period.*"
	status_is 1
}

test_gpioset_with_strict_named_line_check() {
	gpiosim_chip sim0 num_lines=4 line_name=1:foo line_name=2:bar \
				      line_name=3:foobar
	gpiosim_chip sim1 num_lines=8 line_name=0:baz line_name=2:foobar \
				      line_name=4:xyz line_name=7:foobar
	gpiosim_chip sim2 num_lines=16

	run_prog gpioset --strict foobar=active

	output_regex_match ".*line 'foobar' is not unique"
	status_is 1
}

test_gpioset_with_lines_by_offset() {
	# not suggesting this setup makes any sense
	# - just test that we can deal with it
	gpiosim_chip sim0 num_lines=8 line_name=1:6 line_name=6:1

	gpiosim_set_pull sim0 1 pull-down
	gpiosim_set_pull sim0 6 pull-up

	dut_run gpioset --banner --chip "${GPIOSIM_CHIP_NAME[sim0]}" 6=1 1=0

	gpiosim_check_value sim0 1 0
	gpiosim_check_value sim0 6 1
}

test_gpioset_with_lines_strictly_by_name() {
	# not suggesting this setup makes any sense
	# - just test that we can deal with it
	gpiosim_chip sim0 num_lines=8 line_name=1:6 line_name=6:1

	gpiosim_set_pull sim0 1 pull-down
	gpiosim_set_pull sim0 6 pull-up

	dut_run gpioset --banner --by-name --chip "${GPIOSIM_CHIP_NAME[sim0]}" 6=1 1=0

	gpiosim_check_value sim0 1 1
	gpiosim_check_value sim0 6 0
}

test_gpioset_chip_removed() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo
	gpiosim_chip sim1 num_lines=8 line_name=3:bar

	local sim1=${GPIOSIM_CHIP_NAME[sim1]}

	# removing any of the chips, not only the first one, must be noticed
	dut_run gpioset --banner foo=1 bar=1
	dut_regex_match "Setting lines 'foo' and 'bar'..."

	gpiosim_check_value sim0 1 1
	gpiosim_check_value sim1 3 1

	gpiosim_chip_disable sim1

	dut_regex_match ".*chip '$sim1' was removed"
	dut_wait

	status_is 1
}

test_gpioset_toggle_chip_removed() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpioset --banner --toggle 100ms foo=1
	dut_regex_match "Setting line 'foo'..."

	gpiosim_chip_disable sim0

	dut_regex_match ".*unable to set values on '$sim0': No such device"
	dut_wait

	status_is 1
}

test_gpioset_interactive_after_SIGTERM() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo

	dut_run gpioset -i foo=1

	dut_kill -SIGTERM
	dut_wait

	status_is 143
}

test_gpioset_with_no_arguments() {
	run_prog gpioset

	status_is 1
	output_regex_match ".*at least one GPIO line value must be specified"
}

test_gpioset_with_chip_but_no_line_specified() {
	gpiosim_chip sim0 num_lines=8

	run_prog gpioset --chip "${GPIOSIM_CHIP_NAME[sim0]}"

	output_regex_match ".*at least one GPIO line value must be specified"
	status_is 1
}

test_gpioset_with_too_many_lines_on_chip() {
	gpiosim_chip sim0 num_lines=70

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	# shellcheck disable=SC2046
	run_prog gpioset --chip "$sim0" $(seq -f "%g=1" 0 64)

	output_regex_match ".*can only handle up to 64 lines per chip, got 65 on chip '$sim0'"
	status_is 1
}

test_gpioset_with_offset_out_of_range() {
	gpiosim_chip sim0 num_lines=4

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioset --chip "$sim0" 0=1 1=1 2=1 3=1 4=1 5=1

	output_regex_match ".*offset 4 is out of range on chip '$sim0'"
	output_regex_match ".*offset 5 is out of range on chip '$sim0'"
	status_is 1
}

test_gpioset_with_invalid_hold_period() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioset --hold-period=bad --chip "$sim0" 0=1

	output_regex_match ".*invalid period.*"
	status_is 1
}

test_gpioset_with_invalid_value() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	# by name
	run_prog gpioset --chip "$sim0" 0=c

	output_regex_match ".*invalid line value.*"
	status_is 1

	# by value
	run_prog gpioset --chip "$sim0" 0=3

	output_regex_match ".*invalid line value.*"
	status_is 1
}

test_gpioset_with_invalid_offset() {
	gpiosim_chip sim0 num_lines=8

	run_prog gpioset --chip "${GPIOSIM_CHIP_NAME[sim0]}" 4000000000=0

	output_regex_match ".*cannot find line '4000000000'"
	status_is 1
}

test_gpioset_with_invalid_bias() {
	gpiosim_chip sim0 num_lines=8

	run_prog gpioset --bias=bad --chip "${GPIOSIM_CHIP_NAME[sim0]}" 0=1 1=1

	output_regex_match ".*invalid bias.*"
	status_is 1
}

test_gpioset_with_invalid_drive() {
	gpiosim_chip sim0 num_lines=8

	run_prog gpioset --drive=bad --chip "${GPIOSIM_CHIP_NAME[sim0]}" 0=1 1=1

	output_regex_match ".*invalid drive.*"
	status_is 1
}

test_gpioset_with_interactive_and_toggle() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioset --interactive --toggle 1s --chip "$sim0" 0=1

	output_regex_match ".*can't combine interactive with toggle"
	status_is 1
}

test_gpioset_with_interactive_and_daemonize() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioset --interactive --daemonize --chip "$sim0" 0=1

	output_regex_match ".*can't combine interactive with daemonize"
	status_is 1
}

test_gpioset_with_nonexistent_line() {
	run_prog gpioset nonexistent-line=0

	output_regex_match ".*cannot find line 'nonexistent-line'"
	status_is 1
}

test_gpioset_with_same_line_twice() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	# by offset
	run_prog gpioset --chip "$sim0" 0=1 0=1

	output_regex_match ".*lines '0' and '0' are the same line"
	status_is 1

	# by name
	run_prog gpioset --chip "$sim0" foo=1 foo=1

	output_regex_match ".*lines 'foo' and 'foo' are the same line"
	status_is 1

	# by name and offset
	run_prog gpioset --chip "$sim0" foo=1 1=1

	output_regex_match ".*lines 'foo' and '1' are the same line"
	status_is 1

	# by offset and name
	run_prog gpioset --chip "$sim0" 1=1 foo=1

	output_regex_match ".*lines '1' and 'foo' are the same line"
	status_is 1
}

#
# gpiomon test cases
#

test_gpiomon_by_name() {
	gpiosim_chip sim0 num_lines=8 line_name=4:foo

	gpiosim_set_pull sim0 4 pull-up

	dut_run gpiomon --banner --edges=rising foo
	dut_flush

	gpiosim_set_pull sim0 4 pull-down
	gpiosim_set_pull sim0 4 pull-up
	gpiosim_set_pull sim0 4 pull-down
	dut_regex_match "[0-9]+\.[0-9]+\\s+rising\\s+\"foo\""
	assert_fail dut_readable
}

test_gpiomon_by_offset() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	gpiosim_set_pull sim0 4 pull-up

	dut_run gpiomon --banner --edges=rising --chip "$sim0" 4
	dut_regex_match "Monitoring line .*"

	gpiosim_set_pull sim0 4 pull-down
	gpiosim_set_pull sim0 4 pull-up
	gpiosim_set_pull sim0 4 pull-down
	dut_regex_match "[0-9]+\.[0-9]+\\s+rising\\s+$sim0 4"
	assert_fail dut_readable
}

test_gpiomon_by_symlink() {
	gpiosim_chip sim0 num_lines=8
	gpiosim_chip_symlink sim0 .

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	gpiosim_set_pull sim0 4 pull-up

	dut_run gpiomon --banner --edges=rising --chip "$GPIOSIM_CHIP_LINK" 4
	dut_regex_match "Monitoring line .*"

	gpiosim_set_pull sim0 4 pull-down
	gpiosim_set_pull sim0 4 pull-up
	gpiosim_set_pull sim0 4 pull-down
	dut_regex_match "[0-9]+\.[0-9]+\\s+rising\\s+$sim0\\s+4"
	assert_fail dut_readable
}


test_gpiomon_by_chip_and_name() {
	gpiosim_chip sim0 num_lines=8 line_name=0:foo
	gpiosim_chip sim1 num_lines=8 line_name=2:foo

	local sim1=${GPIOSIM_CHIP_NAME[sim1]}

	gpiosim_set_pull sim1 0 pull-up

	dut_run gpiomon --banner --edges=rising --chip "$sim1" foo
	dut_regex_match "Monitoring line .*"

	gpiosim_set_pull sim1 2 pull-down
	gpiosim_set_pull sim1 2 pull-up
	gpiosim_set_pull sim1 2 pull-down
	dut_regex_match "[0-9]+\.[0-9]+\\s+rising\\s+$sim1 2 \"foo\""
	assert_fail dut_readable
}

test_gpiomon_first_matching_named_line() {
	gpiosim_chip sim0 num_lines=4 line_name=1:foo line_name=2:bar \
				      line_name=3:foobar
	gpiosim_chip sim1 num_lines=8 line_name=0:baz line_name=2:foobar \
				      line_name=4:xyz line_name=7:foobar
	gpiosim_chip sim2 num_lines=16

	dut_run gpiomon --banner foobar
	dut_regex_match "Monitoring line .*"

	gpiosim_set_pull sim0 3 pull-up
	dut_regex_match "[0-9]+\.[0-9]+\\s+rising\\s+\"foobar\""
	assert_fail dut_readable
}

test_gpiomon_rising_edge() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	gpiosim_set_pull sim0 4 pull-up

	dut_run gpiomon --banner --edges=rising --chip "$sim0" 4
	dut_flush

	gpiosim_set_pull sim0 4 pull-down
	gpiosim_set_pull sim0 4 pull-up
	gpiosim_set_pull sim0 4 pull-down
	dut_regex_match "[0-9]+\.[0-9]+\\s+rising\\s+$sim0 4"
	assert_fail dut_readable
}

test_gpiomon_falling_edge() {
	gpiosim_chip sim0 num_lines=8
	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	gpiosim_set_pull sim0 4 pull-down

	dut_run gpiomon --banner --edges=falling --chip "$sim0" 4
	dut_flush

	gpiosim_set_pull sim0 4 pull-up
	gpiosim_set_pull sim0 4 pull-down
	gpiosim_set_pull sim0 4 pull-up
	dut_regex_match "[0-9]+\.[0-9]+\\s+falling\\s+$sim0 4"
	assert_fail dut_readable
}

test_gpiomon_both_edges() {
	gpiosim_chip sim0 num_lines=8
	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpiomon --banner --edges=both --chip "$sim0" 4
	dut_regex_match "Monitoring line .*"

	gpiosim_set_pull sim0 4 pull-up
	dut_regex_match "[0-9]+\.[0-9]+\\s+rising\\s+$sim0 4"

	gpiosim_set_pull sim0 4 pull-down
	dut_regex_match "[0-9]+\.[0-9]+\\s+falling\\s+$sim0 4"
}

test_gpiomon_with_pull_up() {
	gpiosim_chip sim0 num_lines=8
	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	gpiosim_set_pull sim0 4 pull-down

	dut_run gpiomon --banner --bias=pull-up --chip "$sim0" 4
	dut_flush

	gpiosim_set_pull sim0 4 pull-down
	dut_regex_match "[0-9]+\.[0-9]+\\s+falling\\s+$sim0 4"

	assert_fail dut_readable
}

test_gpiomon_with_pull_down() {
	gpiosim_chip sim0 num_lines=8
	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	gpiosim_set_pull sim0 4 pull-up

	dut_run gpiomon --banner --bias=pull-down --chip "$sim0" 4
	dut_flush

	gpiosim_set_pull sim0 4 pull-up

	dut_regex_match "[0-9]+\.[0-9]+\\s+rising\\s+$sim0 4"

	assert_fail dut_readable
}

test_gpiomon_with_active_low() {
	gpiosim_chip sim0 num_lines=8
	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	gpiosim_set_pull sim0 4 pull-up

	dut_run gpiomon --banner --active-low --chip "$sim0" 4
	dut_flush

	gpiosim_set_pull sim0 4 pull-down
	dut_regex_match "[0-9]+\.[0-9]+\\s+rising\\s+$sim0 4"

	gpiosim_set_pull sim0 4 pull-up
	dut_regex_match "[0-9]+\.[0-9]+\\s+falling\\s+$sim0 4"

	assert_fail dut_readable
}

test_gpiomon_with_consumer() {
	gpiosim_chip sim0 num_lines=4 line_name=1:foo line_name=2:bar
	gpiosim_chip sim1 num_lines=8 line_name=3:baz line_name=4:xyz

	dut_run gpiomon --banner --consumer gpio-tools-tests foo baz

	run_prog gpioinfo

	output_regex_match "\\s+line\\s+0:\\s+unnamed\\s+input"
	output_regex_match \
"\\s+line\\s+1:\\s+\"foo\"\\s+input edges=both consumer=\"gpio-tools-tests\""
	output_regex_match \
"\\s+line\\s+3:\\s+\"baz\"\\s+input edges=both consumer=\"gpio-tools-tests\""
	status_is 0
}

test_gpiomon_with_quiet_mode() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpiomon --banner --edges=rising --quiet --chip "$sim0" 4
	dut_flush

	gpiosim_set_pull sim0 4 pull-up
	assert_fail dut_readable
}

test_gpiomon_with_unquoted() {
	gpiosim_chip sim0 num_lines=8 line_name=4:foo

	gpiosim_set_pull sim0 4 pull-up

	dut_run gpiomon --banner --unquoted --edges=rising foo
	dut_flush

	gpiosim_set_pull sim0 4 pull-down
	gpiosim_set_pull sim0 4 pull-up
	gpiosim_set_pull sim0 4 pull-down
	dut_regex_match "[0-9]+\.[0-9]+\\s+rising\\s+foo"
	assert_fail dut_readable
}

test_gpiomon_with_num_events() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	# redirect, as gpiomon exits after 4 events
	dut_run_redirect gpiomon --num-events=4 --chip "$sim0" 4

	gpiosim_set_pull sim0 4 pull-up
	sleep 0.01
	gpiosim_set_pull sim0 4 pull-down
	sleep 0.01
	gpiosim_set_pull sim0 4 pull-up
	sleep 0.01
	gpiosim_set_pull sim0 4 pull-down
	sleep 0.01

	dut_wait
	status_is 0
	dut_read_redirect

	regex_matches "[0-9]+\.[0-9]+\\s+rising\\s+$sim0 4" "${lines[0]}"
	regex_matches "[0-9]+\.[0-9]+\\s+falling\\s+$sim0 4" "${lines[1]}"
	regex_matches "[0-9]+\.[0-9]+\\s+rising\\s+$sim0 4" "${lines[2]}"
	regex_matches "[0-9]+\.[0-9]+\\s+falling\\s+$sim0 4" "${lines[3]}"
	num_lines_is 4
}

test_gpiomon_with_debounce_period() {
	gpiosim_chip sim0 num_lines=4 line_name=1:foo line_name=2:bar
	gpiosim_chip sim1 num_lines=8 line_name=3:baz line_name=4:xyz

	dut_run gpiomon --banner --debounce-period 123us foo baz

	run_prog gpioinfo

	output_regex_match "\\s+line\\s+0:\\s+unnamed\\s+input"
	output_regex_match \
"\\s+line\\s+1:\\s+\"foo\"\\s+input edges=both debounce-period=123us"
	output_regex_match \
"\\s+line\\s+3:\\s+\"baz\"\\s+input edges=both debounce-period=123us"
	status_is 0
}

test_gpiomon_with_idle_timeout() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	# redirect, as gpiomon exits
	dut_run_redirect gpiomon --idle-timeout 10ms --chip "$sim0" 4

	dut_wait
	status_is 0
	dut_read_redirect
	num_lines_is 0
}

test_gpiomon_multiple_lines() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpiomon --banner --format=%o --chip "$sim0" 1 3 2 5 4
	dut_regex_match "Monitoring lines .*"

	gpiosim_set_pull sim0 2 pull-up
	dut_regex_match "2"
	gpiosim_set_pull sim0 3 pull-up
	dut_regex_match "3"
	gpiosim_set_pull sim0 4 pull-up
	dut_regex_match "4"

	assert_fail dut_readable
}

test_gpiomon_multiple_lines_by_name_and_offset() {
	gpiosim_chip sim0 num_lines=4 line_name=1:foo line_name=2:bar

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpiomon --banner --format=%o --chip "$sim0" foo bar 3
	dut_regex_match "Monitoring lines .*"

	gpiosim_set_pull sim0 2 pull-up
	dut_regex_match "2"
	gpiosim_set_pull sim0 3 pull-up
	dut_regex_match "3"
	gpiosim_set_pull sim0 1 pull-up
	dut_regex_match "1"

	assert_fail dut_readable
}

test_gpiomon_multiple_lines_across_multiple_chips() {
	gpiosim_chip sim0 num_lines=4 line_name=1:foo line_name=2:bar
	gpiosim_chip sim1 num_lines=8 line_name=0:baz line_name=4:xyz

	dut_run gpiomon --banner --format=%l foo bar baz
	dut_regex_match "Monitoring lines .*"

	gpiosim_set_pull sim0 2 pull-up
	dut_regex_match "bar"
	gpiosim_set_pull sim1 0 pull-up
	dut_regex_match "baz"
	gpiosim_set_pull sim0 1 pull-up
	dut_regex_match "foo"

	assert_fail dut_readable
}

test_gpiomon_more_than_64_lines_across_multiple_chips() {
	local names0=() names1=() lines=() i

	for i in $(seq 0 39)
	do
		names0+=("line_name=$i:a$i")
		names1+=("line_name=$i:b$i")
		lines+=("a$i" "b$i")
	done

	# the limit of 64 lines applies to each chip separately
	gpiosim_chip sim0 num_lines=40 "${names0[@]}"
	gpiosim_chip sim1 num_lines=40 "${names1[@]}"

	dut_run gpiomon --banner --format=%l "${lines[@]}"
	dut_regex_match "Monitoring lines .*"

	gpiosim_set_pull sim1 39 pull-up
	dut_regex_match "b39"
}

test_gpiomon_banner_with_multiple_lines() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo line_name=2:bar \
				      line_name=3:baz

	dut_run gpiomon --banner foo bar
	dut_regex_match "^Monitoring lines 'foo' and 'bar'...$"
	dut_kill
	dut_wait

	dut_run gpiomon --banner foo bar baz
	dut_regex_match "^Monitoring lines 'foo', 'bar' and 'baz'...$"
}

test_gpiomon_exit_after_SIGTERM() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpiomon --banner --chip "$sim0" 4
	dut_regex_match "Monitoring line .*"

	dut_kill -SIGTERM
	dut_wait

	status_is 143
}

test_gpiomon_with_nonexistent_line() {
	run_prog gpiomon nonexistent-line

	status_is 1
	output_regex_match ".*cannot find line 'nonexistent-line'"
}

test_gpiomon_with_same_line_twice() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	# by offset
	run_prog gpiomon --chip "$sim0" 0 0

	output_regex_match ".*lines '0' and '0' are the same line"
	status_is 1

	# by name
	run_prog gpiomon foo foo

	output_regex_match ".*lines 'foo' and 'foo' are the same line"
	status_is 1

	# by name and offset
	run_prog gpiomon --chip "$sim0" 1 foo

	output_regex_match ".*lines '1' and 'foo' are the same line"
	status_is 1
}

test_gpiomon_with_strict_named_line_check() {
	gpiosim_chip sim0 num_lines=4 line_name=1:foo line_name=2:bar \
				      line_name=3:foobar
	gpiosim_chip sim1 num_lines=8 line_name=0:baz line_name=2:foobar \
				      line_name=4:xyz line_name=7:foobar
	gpiosim_chip sim2 num_lines=16

	run_prog gpiomon --strict foobar

	output_regex_match ".*line 'foobar' is not unique"
	status_is 1
}
test_gpiomon_with_lines_by_offset() {
	# not suggesting this setup makes any sense
	# - just test that we can deal with it
	gpiosim_chip sim0 num_lines=8 line_name=1:6 line_name=6:1

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	gpiosim_set_pull sim0 1 pull-up

	dut_run gpiomon --banner --chip "$sim0" 6 1
	dut_flush

	gpiosim_set_pull sim0 1 pull-down
	dut_regex_match "[0-9]+\.[0-9]+\\s+falling\\s+$sim0 1"

	gpiosim_set_pull sim0 1 pull-up
	dut_regex_match "[0-9]+\.[0-9]+\\s+rising\\s+$sim0 1"

	gpiosim_set_pull sim0 6 pull-up
	dut_regex_match "[0-9]+\.[0-9]+\\s+rising\\s+$sim0 6"

	gpiosim_set_pull sim0 6 pull-down
	dut_regex_match "[0-9]+\.[0-9]+\\s+falling\\s+$sim0 6"

	assert_fail dut_readable
}

test_gpiomon_with_lines_strictly_by_name() {
	# not suggesting this setup makes sense
	# - just test that we can deal with it
	gpiosim_chip sim0 num_lines=8 line_name=1:42 line_name=6:13

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	gpiosim_set_pull sim0 1 pull-up

	dut_run gpiomon --banner --by-name --chip "$sim0" 42 13
	dut_flush

	gpiosim_set_pull sim0 1 pull-down
	dut_regex_match "[0-9]+\.[0-9]+\\s+falling\\s+$sim0 1"

	gpiosim_set_pull sim0 1 pull-up
	dut_regex_match "[0-9]+\.[0-9]+\\s+rising\\s+$sim0 1"

	gpiosim_set_pull sim0 6 pull-up
	dut_regex_match "[0-9]+\.[0-9]+\\s+rising\\s+$sim0 6"

	gpiosim_set_pull sim0 6 pull-down
	dut_regex_match "[0-9]+\.[0-9]+\\s+falling\\s+$sim0 6"

	assert_fail dut_readable
}

test_gpiomon_with_no_arguments() {
	run_prog gpiomon

	output_regex_match ".*at least one GPIO line must be specified"
	status_is 1
}

test_gpiomon_with_no_line_specified() {
	gpiosim_chip sim0 num_lines=8

	run_prog gpiomon --chip "${GPIOSIM_CHIP_NAME[sim0]}"

	output_regex_match ".*at least one GPIO line must be specified"
	status_is 1
}

test_gpiomon_with_offset_out_of_range() {
	gpiosim_chip sim0 num_lines=4

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpiomon --chip "$sim0" 5

	output_regex_match ".*offset 5 is out of range on chip '$sim0'"
	status_is 1
}

test_gpiomon_with_invalid_bias() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpiomon --bias=bad -c "$sim0" 0 1

	output_regex_match ".*invalid bias.*"
	status_is 1
}

test_gpiomon_with_invalid_debounce_period() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpiomon --debounce-period bad -c "$sim0" 0 1

	output_regex_match ".*invalid period: bad"
	status_is 1
}

test_gpiomon_with_invalid_idle_timeout() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpiomon --idle-timeout bad -c "$sim0" 0 1

	output_regex_match ".*invalid period: bad"
	status_is 1
}

test_gpiomon_with_malformed_num_events() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	for num in "" " 1" "+1"
	do
		run_prog gpiomon --num-events "$num" -c "$sim0" 0

		assertContains "$output" "invalid number: '$num'"
		status_is 1
	done
}

test_gpiomon_with_custom_format_event_type_offset() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpiomon --banner "--format=%e %o" -c "$sim0" 4
	dut_flush

	gpiosim_set_pull sim0 4 pull-up
	dut_read
	output_is "1 4"
}

test_gpiomon_with_custom_format_event_type_offset_joined() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpiomon --banner "--format=%e%o" -c "$sim0" 4
	dut_flush

	gpiosim_set_pull sim0 4 pull-up
	dut_read
	output_is "14"
}

test_gpiomon_with_custom_format_edge_chip_and_line() {
	gpiosim_chip sim0 num_lines=8 line_name=4:baz

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpiomon --banner "--format=%e %o %E %c %l" -c "$sim0" baz
	dut_flush

	gpiosim_set_pull sim0 4 pull-up
	dut_regex_match "1 4 rising $sim0 baz"
}

test_gpiomon_with_custom_format_seconds_timestamp() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpiomon --banner "--format=%e %o %S" -c "$sim0" 4
	dut_flush

	gpiosim_set_pull sim0 4 pull-up
	dut_regex_match "1 4 [0-9]+\\.[0-9]+"
}

test_gpiomon_with_custom_format_UTC_timestamp() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpiomon --banner "--format=%U %e %o " --event-clock=realtime \
		-c "$sim0" 4
	dut_flush

	gpiosim_set_pull sim0 4 pull-up
	dut_regex_match \
"[0-9][0-9][0-9][0-9]-[0-1][0-9]-[0-3][0-9]T[0-2][0-9]:[0-5][0-9]:[0-5][0-9]\\.[0-9]+Z 1 4"
}

test_gpiomon_with_custom_format_localtime_timestamp() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpiomon --banner "--format=%L %e %o" --event-clock=realtime \
		-c "$sim0" 4
	dut_flush

	gpiosim_set_pull sim0 4 pull-up
	dut_regex_match \
"[0-9][0-9][0-9][0-9]-[0-1][0-9]-[0-3][0-9]T[0-2][0-9]:[0-5][0-9]:[0-5][0-9]\\.[0-9]+ 1 4"
}

test_gpiomon_with_custom_format_double_percent_sign() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpiomon --banner "--format=start%%end" -c "$sim0" 4
	dut_flush

	gpiosim_set_pull sim0 4 pull-up
	dut_read
	output_is "start%end"
}

test_gpiomon_with_custom_format_double_percent_sign_event_type_specifier() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpiomon --banner "--format=%%e" -c "$sim0" 4
	dut_flush

	gpiosim_set_pull sim0 4 pull-up
	dut_read
	output_is "%e"
}

test_gpiomon_with_custom_format_single_percent_sign() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpiomon --banner "--format=%" -c "$sim0" 4
	dut_flush

	gpiosim_set_pull sim0 4 pull-up
	dut_read
	output_is "%"
}

test_gpiomon_with_custom_format_single_percent_sign_between_other_characters() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpiomon --banner "--format=foo % bar" -c "$sim0" 4
	dut_flush

	gpiosim_set_pull sim0 4 pull-up
	dut_read
	output_is "foo % bar"
}

test_gpiomon_with_custom_format_unknown_specifier() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpiomon --banner "--format=%x" -c "$sim0" 4
	dut_flush

	gpiosim_set_pull sim0 4 pull-up
	dut_read
	output_is "%x"
}

test_gpiomon_with_initial_state() {
	gpiosim_chip sim0 num_lines=8

	gpiosim_set_pull sim0 2 pull-up
	gpiosim_set_pull sim0 3 pull-up
	gpiosim_set_pull sim0 5 pull-up
	gpiosim_set_pull sim0 7 pull-up

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpiomon --initial-state --chip "$sim0" 0 1 2 3 4 5 6 7
	dut_read
	dut_kill

	output_is "\"0\"=inactive \"1\"=inactive \"2\"=active \"3\"=active \"4\"=inactive \"5\"=active \"6\"=inactive \"7\"=active"
}

test_gpiomon_with_initial_state_on_multiple_chips() {
	gpiosim_chip sim0 num_lines=4 line_name=1:foo
	gpiosim_chip sim1 num_lines=4 line_name=2:bar

	gpiosim_set_pull sim0 1 pull-up
	gpiosim_set_pull sim1 2 pull-up

	dut_run gpiomon --initial-state foo bar
	dut_read
	dut_kill

	output_is "\"foo\"=active \"bar\"=active"
	num_lines_is 1
}

test_gpiomon_quiet_with_initial_state() {
	gpiosim_chip sim0 num_lines=8 line_name=4:foo

	dut_run gpiomon --quiet --initial-state foo
	dut_read
	dut_kill

	output_is ""
}

test_gpiomon_with_stdout_write_error() {
	gpiosim_chip sim0 num_lines=4

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	coproc timeout 10s gpiomon --num-events=1 --chip "$sim0" 0 2>&1 >/dev/full
	DUT_PID=$COPROC_PID

	# give the process time to request the line
	sleep 0.2
	gpiosim_set_pull sim0 0 pull-up

	dut_regex_match ".*error writing to stdout: No space left on device"
	dut_wait
	status_is 1
}

#
# gpionotify test cases
#

test_gpionotify_by_name() {
	gpiosim_chip sim0 num_lines=8 line_name=4:foo

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpionotify --banner foo
	dut_regex_match "Watching line .*"

	request_release_line "$sim0" 4

	dut_regex_match "[0-9]+\.[0-9]+\\s+requested\\s+\"foo\""
	dut_regex_match "[0-9]+\.[0-9]+\\s+released\\s+\"foo\""
	# tools currently have no way to generate a reconfig event
}

test_gpionotify_by_offset() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpionotify --banner --chip "$sim0" 4
	dut_regex_match "Watching line .*"

	request_release_line "$sim0" 4
	dut_regex_match "[0-9]+\.[0-9]+\\s+requested\\s+$sim0 4"
	dut_regex_match "[0-9]+\.[0-9]+\\s+released\\s+$sim0 4"

	assert_fail dut_readable
}

test_gpionotify_by_symlink() {
	gpiosim_chip sim0 num_lines=8
	gpiosim_chip_symlink sim0 .

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpionotify --banner --chip "$GPIOSIM_CHIP_LINK" 4
	dut_regex_match "Watching line .*"

	request_release_line "$sim0" 4
	dut_regex_match "[0-9]+\.[0-9]+\\s+requested\\s+$sim0\\s+4"
	dut_regex_match "[0-9]+\.[0-9]+\\s+released\\s+$sim0\\s+4"

	assert_fail dut_readable
}

test_gpionotify_by_chip_and_name() {
	gpiosim_chip sim0 num_lines=8 line_name=4:foo
	gpiosim_chip sim1 num_lines=8 line_name=2:foo

	local sim1=${GPIOSIM_CHIP_NAME[sim1]}

	dut_run gpionotify --banner --chip "$sim1" foo
	dut_regex_match "Watching line .*"

	request_release_line "$sim1" 2
	dut_regex_match "[0-9]+\.[0-9]+\\s+requested\\s+$sim1 2 \"foo\""
	dut_regex_match "[0-9]+\.[0-9]+\\s+released\\s+$sim1 2 \"foo\""

	assert_fail dut_readable
}

test_gpionotify_first_matching_named_line() {
	gpiosim_chip sim0 num_lines=4 line_name=1:foo line_name=2:bar \
				      line_name=3:foobar
	gpiosim_chip sim1 num_lines=8 line_name=0:baz line_name=2:foobar \
				      line_name=4:xyz line_name=7:foobar
	gpiosim_chip sim2 num_lines=16

	dut_run gpionotify --banner foobar
	dut_regex_match "Watching line .*"

	request_release_line "${GPIOSIM_CHIP_NAME[sim0]}" 3
	dut_regex_match "[0-9]+\.[0-9]+\\s+requested\\s+\"foobar\""
	dut_regex_match "[0-9]+\.[0-9]+\\s+released\\s+\"foobar\""

	assert_fail dut_readable
}

test_gpionotify_with_requested() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	gpiosim_set_pull sim0 4 pull-up

	dut_run gpionotify --banner --event=requested --chip "$sim0" 4
	dut_flush

	request_release_line "${GPIOSIM_CHIP_NAME[sim0]}" 4
	dut_regex_match "[0-9]+\.[0-9]+\\s+requested\\s+$sim0 4"
	assert_fail dut_readable
}

test_gpionotify_with_released() {
	gpiosim_chip sim0 num_lines=8
	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	gpiosim_set_pull sim0 4 pull-down

	dut_run gpionotify --banner --event=released --chip "$sim0" 4
	dut_flush

	request_release_line "${GPIOSIM_CHIP_NAME[sim0]}" 4
	dut_regex_match "[0-9]+\.[0-9]+\\s+released\\s+$sim0 4"
	assert_fail dut_readable
}

test_gpionotify_with_quiet_mode() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpionotify --banner --quiet --chip "$sim0" 4
	dut_flush

	request_release_line "${GPIOSIM_CHIP_NAME[sim0]}" 4
	assert_fail dut_readable
}

test_gpionotify_with_unquoted() {
	gpiosim_chip sim0 num_lines=8 line_name=4:foo

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpionotify --banner --unquoted foo
	dut_regex_match "Watching line .*"

	request_release_line "$sim0" 4

	dut_regex_match "[0-9]+\.[0-9]+\\s+requested\\s+foo"
	dut_regex_match "[0-9]+\.[0-9]+\\s+released\\s+foo"
}

test_gpionotify_with_num_events() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	# redirect, as gpionotify exits after 4 events
	dut_run_redirect gpionotify --num-events=4 --chip "$sim0" 3 4


	request_release_line "${GPIOSIM_CHIP_NAME[sim0]}" 4
	request_release_line "${GPIOSIM_CHIP_NAME[sim0]}" 3

	dut_wait
	status_is 0
	dut_read_redirect

	regex_matches "[0-9]+\.[0-9]+\\s+requested\\s+$sim0 4" "${lines[0]}"
	regex_matches "[0-9]+\.[0-9]+\\s+released\\s+$sim0 4" "${lines[1]}"
	regex_matches "[0-9]+\.[0-9]+\\s+requested\\s+$sim0 3" "${lines[2]}"
	regex_matches "[0-9]+\.[0-9]+\\s+released\\s+$sim0 3" "${lines[3]}"
	num_lines_is 4
}

test_gpionotify_with_idle_timeout() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	# redirect, as gpionotify exits
	dut_run_redirect gpionotify --idle-timeout 10ms --chip "$sim0" 3 4

	dut_wait
	status_is 0
	dut_read_redirect

	num_lines_is 0
}

test_gpionotify_multiple_lines() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpionotify --banner --chip "$sim0" 1 2 3 4 5
	dut_regex_match "Watching lines .*"

	request_release_line "$sim0" 2
	dut_regex_match "[0-9]+\.[0-9]+\\s+requested\\s+$sim0 2"
	dut_regex_match "[0-9]+\.[0-9]+\\s+released\\s+$sim0 2"

	request_release_line "$sim0" 3
	dut_regex_match "[0-9]+\.[0-9]+\\s+requested\\s+$sim0 3"
	dut_regex_match "[0-9]+\.[0-9]+\\s+released\\s+$sim0 3"

	request_release_line "$sim0" 4
	dut_regex_match "[0-9]+\.[0-9]+\\s+requested\\s+$sim0 4"
	dut_regex_match "[0-9]+\.[0-9]+\\s+released\\s+$sim0 4"

	assert_fail dut_readable
}

test_gpionotify_more_than_64_lines() {
	gpiosim_chip sim0 num_lines=70

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	# lines are watched one by one, there's no limit on their number
	# shellcheck disable=SC2046
	dut_run gpionotify --banner --chip "$sim0" $(seq 0 69)
	dut_regex_match "Watching lines .*"

	request_release_line "$sim0" 69
	dut_regex_match "[0-9]+\.[0-9]+\\s+requested\\s+$sim0 69"
	dut_regex_match "[0-9]+\.[0-9]+\\s+released\\s+$sim0 69"
}

test_gpionotify_multiple_lines_by_name_and_offset() {
	gpiosim_chip sim0 num_lines=4 line_name=1:foo line_name=2:bar

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpionotify --banner --chip "$sim0" bar foo 3
	dut_regex_match "Watching lines .*"

	request_release_line "$sim0" 2
	dut_regex_match "[0-9]+\.[0-9]+\\s+requested\\s+$sim0 2\\s+\"bar\""
	dut_regex_match "[0-9]+\.[0-9]+\\s+released\\s+$sim0 2\\s+\"bar\""

	request_release_line "$sim0" 1
	dut_regex_match "[0-9]+\.[0-9]+\\s+requested\\s+$sim0 1\\s+\"foo\""
	dut_regex_match "[0-9]+\.[0-9]+\\s+released\\s+$sim0 1\\s+\"foo\""

	request_release_line "$sim0" 3
	dut_regex_match "[0-9]+\.[0-9]+\\s+requested\\s+$sim0 3"
	dut_regex_match "[0-9]+\.[0-9]+\\s+released\\s+$sim0 3"

	assert_fail dut_readable
}

test_gpionotify_multiple_lines_across_multiple_chips() {
	gpiosim_chip sim0 num_lines=4 line_name=1:foo line_name=2:bar
	gpiosim_chip sim1 num_lines=8 line_name=0:baz line_name=4:xyz

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}
	local sim1=${GPIOSIM_CHIP_NAME[sim1]}

	dut_run gpionotify --banner baz bar foo xyz
	dut_regex_match "Watching lines .*"

	request_release_line "$sim0" 2
	dut_regex_match "[0-9]+\.[0-9]+\\s+requested\\s+\"bar\""
	dut_regex_match "[0-9]+\.[0-9]+\\s+released\\s+\"bar\""

	request_release_line "$sim0" 1
	dut_regex_match "[0-9]+\.[0-9]+\\s+requested\\s+\"foo\""
	dut_regex_match "[0-9]+\.[0-9]+\\s+released\\s+\"foo\""

	request_release_line "$sim1" 4
	dut_regex_match "[0-9]+\.[0-9]+\\s+requested\\s+\"xyz\""
	dut_regex_match "[0-9]+\.[0-9]+\\s+released\\s+\"xyz\""

	request_release_line "$sim1" 0
	dut_regex_match "[0-9]+\.[0-9]+\\s+requested\\s+\"baz\""
	dut_regex_match "[0-9]+\.[0-9]+\\s+released\\s+\"baz\""

	assert_fail dut_readable
}

test_gpionotify_do_not_watch_lines_on_wrong_chip() {
	gpiosim_chip sim0 num_lines=4 line_name=2:foo
	gpiosim_chip sim1 num_lines=8 line_name=4:bar

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}
	local sim1=${GPIOSIM_CHIP_NAME[sim1]}

	dut_run gpionotify --banner foo bar
	dut_regex_match "Watching lines .*"

	# Toggle sim1 offset 2 - this is foo's offset but on the wrong chip, so
	# it must not be watched and must not produce any event. Doing it before
	# the legitimate bar event guarantees that a spurious event, if emitted,
	# would be read first from sim1's event buffer.
	request_release_line "$sim1" 2

	request_release_line "$sim1" 4
	dut_regex_match "[0-9]+\.[0-9]+\\s+requested\\s+\"bar\""
	dut_regex_match "[0-9]+\.[0-9]+\\s+released\\s+\"bar\""

	assert_fail dut_readable
}

test_gpionotify_exit_after_SIGTERM() {
	gpiosim_chip sim0 num_lines=8

	dut_run gpionotify --banner --chip "${GPIOSIM_CHIP_NAME[sim0]}" 4
	dut_regex_match "Watching line .*"

	dut_kill -SIGTERM
	dut_wait

	status_is 143
}

test_gpionotify_with_nonexistent_line() {
	run_prog gpionotify nonexistent-line

	status_is 1
	output_regex_match ".*cannot find line 'nonexistent-line'"
}

test_gpionotify_with_same_line_twice() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	# by offset
	run_prog gpionotify --chip "$sim0" 0 0

	output_regex_match ".*lines '0' and '0' are the same line"
	num_lines_is 1
	status_is 1

	# by name
	run_prog gpionotify foo foo

	output_regex_match ".*lines 'foo' and 'foo' are the same line"
	num_lines_is 1
	status_is 1

	# by name and offset
	run_prog gpionotify --chip "$sim0" 1 foo

	output_regex_match ".*lines '1' and 'foo' are the same line"
	num_lines_is 1
	status_is 1
}

test_gpionotify_with_strict_named_line_check() {
	gpiosim_chip sim0 num_lines=4 line_name=1:foo line_name=2:bar \
				      line_name=3:foobar
	gpiosim_chip sim1 num_lines=8 line_name=0:baz line_name=2:foobar \
				      line_name=4:xyz line_name=7:foobar
	gpiosim_chip sim2 num_lines=16

	run_prog gpionotify --strict foobar

	output_regex_match ".*line 'foobar' is not unique"
	status_is 1
}

test_gpionotify_with_lines_by_offset() {
	# not suggesting this setup makes any sense
	# - just test that we can deal with it
	gpiosim_chip sim0 num_lines=8 line_name=1:6 line_name=6:1

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpionotify --banner --chip "$sim0" 1
	dut_flush

	request_release_line "$sim0" 1
	dut_regex_match "[0-9]+\.[0-9]+\\s+requested\\s+$sim0 1"
	dut_regex_match "[0-9]+\.[0-9]+\\s+released\\s+$sim0 1"

	request_release_line "$sim0" 6

	assert_fail dut_readable
}

test_gpionotify_with_lines_strictly_by_name() {
	# not suggesting this setup makes any sense
	# - just test that we can deal with it
	gpiosim_chip sim0 num_lines=8 line_name=1:6 line_name=6:1

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpionotify --banner --by-name --chip "$sim0" 1
	dut_flush

	request_release_line "$sim0" 6
	dut_regex_match "[0-9]+\.[0-9]+\\s+requested\\s+$sim0 6 \"1\""
	dut_regex_match "[0-9]+\.[0-9]+\\s+released\\s+$sim0 6 \"1\""

	request_release_line "$sim0" 1
	assert_fail dut_readable
}

test_gpionotify_with_no_arguments() {
	run_prog gpionotify

	output_regex_match ".*at least one GPIO line must be specified"
	status_is 1
}

test_gpionotify_with_no_line_specified() {
	gpiosim_chip sim0 num_lines=8

	run_prog gpionotify --chip "${GPIOSIM_CHIP_NAME[sim0]}"

	output_regex_match ".*at least one GPIO line must be specified"
	status_is 1
}

test_gpionotify_with_offset_out_of_range() {
	gpiosim_chip sim0 num_lines=4

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpionotify --chip "$sim0" 5

	output_regex_match ".*offset 5 is out of range on chip '$sim0'"
	status_is 1
}

test_gpionotify_with_invalid_idle_timeout() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpionotify --idle-timeout bad -c "$sim0" 0 1

	output_regex_match ".*invalid period: bad"
	status_is 1
}

test_gpionotify_with_invalid_event_type() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpionotify --event bad -c "$sim0" 0

	output_regex_match ".*invalid event type: bad"
	status_is 1
}

test_gpionotify_with_custom_format_event_type_offset() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpionotify --banner --event=requested "--format=%e %o" -c "$sim0" 4
	dut_flush

	request_release_line "$sim0" 4
	dut_read
	output_is "1 4"
}

test_gpionotify_with_custom_format_event_type_offset_joined() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpionotify --banner --event=requested "--format=%e%o" -c "$sim0" 4
	dut_flush

	request_release_line "$sim0" 4
	dut_read
	output_is "14"
}

test_gpionotify_with_custom_format_event_chip_and_line() {
	gpiosim_chip sim0 num_lines=8 line_name=4:baz

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpionotify --banner --event=released \
		"--format=%e %o %E %c %l" -c "$sim0" baz
	dut_flush

	request_release_line "$sim0" 4
	dut_regex_match "2 4 released $sim0 baz"
}

test_gpionotify_with_custom_format_seconds_timestamp() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpionotify --banner --event=requested "--format=%e %o %S" \
		-c "$sim0" 4
	dut_flush

	request_release_line "$sim0" 4
	dut_regex_match "1 4 [0-9]+\\.[0-9]+"
}

test_gpionotify_with_custom_format_UTC_timestamp() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpionotify --banner --event=released \
		"--format=%U %e %o" -c "$sim0" 4
	dut_flush

	request_release_line "$sim0" 4
	dut_regex_match \
"[0-9][0-9][0-9][0-9]-[0-1][0-9]-[0-3][0-9]T[0-2][0-9]:[0-5][0-9]:[0-5][0-9]\\.[0-9]+Z 2 4"
}

test_gpionotify_with_custom_format_localtime_timestamp() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpionotify --banner --event=released \
		"--format=%L %e %o" -c "$sim0" 4
	dut_flush

	request_release_line "$sim0" 4
	dut_regex_match \
"[0-9][0-9][0-9][0-9]-[0-1][0-9]-[0-3][0-9]T[0-2][0-9]:[0-5][0-9]:[0-5][0-9]\\.[0-9]+ 2 4"
}

test_gpionotify_with_custom_format_double_percent_sign() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpionotify --banner --event=requested "--format=start%%end" \
		-c "$sim0" 4
	dut_flush

	request_release_line "$sim0" 4
	dut_read
	output_is "start%end"
}

test_gpionotify_with_custom_format_double_percent_sign_event_type_specifier() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpionotify --banner --event=requested "--format=%%e" -c "$sim0" 4
	dut_flush

	request_release_line "$sim0" 4
	dut_read
	output_is "%e"
}

test_gpionotify_with_custom_format_single_percent_sign() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpionotify --banner --event=requested "--format=%" -c "$sim0" 4
	dut_flush

	request_release_line "$sim0" 4
	dut_read
	output_is "%"
}

test_gpionotify_with_custom_format_single_percent_sign_between_other_characters() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpionotify --banner --event=requested "--format=foo % bar" -c "$sim0" 4
	dut_flush

	request_release_line "$sim0" 4
	dut_read
	output_is "foo % bar"
}

test_gpionotify_with_custom_format_unknown_specifier() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpionotify --banner --event=requested "--format=%x" -c "$sim0" 4
	dut_flush

	request_release_line "$sim0" 4
	dut_read
	output_is "%x"
}

test_gpionotify_with_stdout_write_error() {
	gpiosim_chip sim0 num_lines=4

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	coproc timeout 10s gpionotify --num-events=1 --chip "$sim0" 0 2>&1 >/dev/full
	DUT_PID=$COPROC_PID

	# give the process time to start watching the line
	sleep 0.2
	request_release_line "$sim0" 0

	dut_regex_match ".*error writing to stdout: No space left on device"
	dut_wait
	status_is 1
}

#
# gpioctl test cases
#

test_gpioctl_request_by_offset() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request 2
	status_is 0

	# the line is held by the daemon even though the client has exited
	run_prog gpioinfo --chip "$sim0" 2
	output_regex_match "$sim0 2\\s+unnamed\\s+input consumer=\"gpioctl\""
	status_is 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_prints_id() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request 2
	status_is 0
	output_is "request0"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_id_increments() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request 2
	status_is 0
	output_is "request0"

	run_prog gpioctl -c "$sim0" request 3
	status_is 0
	output_is "request1"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_by_name() {
	gpiosim_chip sim0 num_lines=8 line_name=2:foo

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl request foo
	status_is 0

	run_prog gpioinfo --chip "$sim0" 2
	output_regex_match "$sim0 2\\s+\"foo\"\\s+input consumer=\"gpioctl\""
	status_is 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_by_name_with_chip() {
	gpiosim_chip sim0 num_lines=8 line_name=2:foo

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request foo
	status_is 0

	run_prog gpioinfo --chip "$sim0" 2
	output_regex_match "$sim0 2\\s+\"foo\"\\s+input consumer=\"gpioctl\""
	status_is 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_with_consumer() {
	gpiosim_chip sim0 num_lines=8 line_name=2:foo

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" --consumer gpio-tools-tests request foo
	status_is 0

	run_prog gpioinfo --chip "$sim0" 2
	output_regex_match "$sim0 2\\s+\"foo\"\\s+input consumer=\"gpio-tools-tests\""
	status_is 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_multiple_lines() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" -C multi request 0 1 2 3
	status_is 0

	run_prog gpioinfo --chip "$sim0"
	output_regex_match "\\s+line\\s+0:\\s+unnamed\\s+input consumer=\"multi\""
	output_regex_match "\\s+line\\s+1:\\s+unnamed\\s+input consumer=\"multi\""
	output_regex_match "\\s+line\\s+2:\\s+unnamed\\s+input consumer=\"multi\""
	output_regex_match "\\s+line\\s+3:\\s+unnamed\\s+input consumer=\"multi\""
	status_is 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_multiple_lines_by_name() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo line_name=3:bar line_name=5:xyz

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" -C multi request bar foo xyz
	status_is 0

	run_prog gpioinfo --chip "$sim0" foo bar xyz
	output_regex_match "$sim0 1\\s+\"foo\"\\s+input consumer=\"multi\""
	output_regex_match "$sim0 3\\s+\"bar\"\\s+input consumer=\"multi\""
	output_regex_match "$sim0 5\\s+\"xyz\"\\s+input consumer=\"multi\""
	status_is 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_by_name_flag() {
	# a numeric-looking name is resolved as a name with --by-name
	gpiosim_chip sim0 num_lines=8 line_name=4:5

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" --by-name request 5
	status_is 0

	run_prog gpioinfo --chip "$sim0" 4
	output_regex_match "$sim0 4\\s+\"5\"\\s+input consumer=\"gpioctl\""
	status_is 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_nonexistent_line() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request nosuchline
	status_is 1
	output_regex_match ".*cannot find line 'nosuchline'"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_multiple_chips() {
	gpiosim_chip sim0 num_lines=8 line_name=0:foo
	gpiosim_chip sim1 num_lines=8 line_name=0:bar

	# resolving lines from more than one chip at a time is rejected
	run_prog gpioctl request foo bar
	status_is 1
	output_regex_match ".*can only manipulate lines from one chip at a time"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_input_direction() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --input 2
	status_is 0

	run_prog gpioinfo --chip "$sim0" 2
	output_regex_match "$sim0 2\\s+unnamed\\s+input consumer=\"gpioctl\""
	status_is 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_output_direction() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --output 2
	status_is 0

	run_prog gpioinfo --chip "$sim0" 2
	output_regex_match "$sim0 2\\s+unnamed\\s+output consumer=\"gpioctl\""
	status_is 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_output_with_values() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --output 0=active 1=inactive 2=active
	status_is 0

	gpiosim_check_value sim0 0 1
	gpiosim_check_value sim0 1 0
	gpiosim_check_value sim0 2 1

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_output_with_numeric_values() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --output 0=0 1=1 2=0
	status_is 0

	gpiosim_check_value sim0 0 0
	gpiosim_check_value sim0 1 1
	gpiosim_check_value sim0 2 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_active_low() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --active-low 2
	status_is 0

	run_prog gpioinfo --chip "$sim0" 2
	output_regex_match "$sim0 2\\s+unnamed\\s+input active-low consumer=\"gpioctl\""
	status_is 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_output_active_low_with_values() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --output --active-low 0=active 1=inactive
	status_is 0

	gpiosim_check_value sim0 0 0
	gpiosim_check_value sim0 1 1

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_bias_pull_up() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --pull-up 2
	status_is 0

	run_prog gpioinfo --chip "$sim0" 2
	output_regex_match "$sim0 2\\s+unnamed\\s+input bias=pull-up consumer=\"gpioctl\""
	status_is 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_bias_pull_down() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --pull-down 2
	status_is 0

	run_prog gpioinfo --chip "$sim0" 2
	output_regex_match "$sim0 2\\s+unnamed\\s+input bias=pull-down consumer=\"gpioctl\""
	status_is 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_bias_disabled() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --bias-disabled 2
	status_is 0

	run_prog gpioinfo --chip "$sim0" 2
	output_regex_match "$sim0 2\\s+unnamed\\s+input bias=disabled consumer=\"gpioctl\""
	status_is 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_drive_open_drain() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --output --open-drain 2
	status_is 0

	run_prog gpioinfo --chip "$sim0" 2
	output_regex_match "$sim0 2\\s+unnamed\\s+output drive=open-drain consumer=\"gpioctl\""
	status_is 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_drive_open_source() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --output --open-source 2
	status_is 0

	run_prog gpioinfo --chip "$sim0" 2
	output_regex_match "$sim0 2\\s+unnamed\\s+output drive=open-source consumer=\"gpioctl\""
	status_is 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_drive_push_pull() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --output --push-pull 2
	status_is 0

	run_prog gpioinfo --chip "$sim0" 2
	output_regex_match "$sim0 2\\s+unnamed\\s+output consumer=\"gpioctl\""
	status_is 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_rising_edge() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --rising-edge 2
	status_is 0

	run_prog gpioinfo --chip "$sim0" 2
	output_regex_match "$sim0 2\\s+unnamed\\s+input edges=rising consumer=\"gpioctl\""
	status_is 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_falling_edge() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --falling-edge 2
	status_is 0

	run_prog gpioinfo --chip "$sim0" 2
	output_regex_match "$sim0 2\\s+unnamed\\s+input edges=falling consumer=\"gpioctl\""
	status_is 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_both_edges() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --both-edges 2
	status_is 0

	run_prog gpioinfo --chip "$sim0" 2
	output_regex_match "$sim0 2\\s+unnamed\\s+input edges=both consumer=\"gpioctl\""
	status_is 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_debounce_period() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --both-edges --debounce-period=10ms 2
	status_is 0

	run_prog gpioinfo --chip "$sim0" 2
	output_regex_match \
"$sim0 2\\s+unnamed\\s+input edges=both debounce-period=10ms consumer=\"gpioctl\""
	status_is 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_bias_settings_mutually_exclusive() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}
	local msg=".*--pull-up, --pull-down and --bias-disabled are mutually exclusive"

	run_prog gpioctl -c "$sim0" request --pull-up --pull-down 2
	status_is 1
	output_regex_match "$msg"

	run_prog gpioctl -c "$sim0" request --pull-up --bias-disabled 2
	status_is 1
	output_regex_match "$msg"

	run_prog gpioctl -c "$sim0" request --pull-down --bias-disabled 2
	status_is 1
	output_regex_match "$msg"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_drive_settings_mutually_exclusive() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}
	local msg=".*--push-pull, --open-drain and --open-source are mutually exclusive"

	run_prog gpioctl -c "$sim0" request --output --open-drain --open-source 2
	status_is 1
	output_regex_match "$msg"

	run_prog gpioctl -c "$sim0" request --output --push-pull --open-drain 2
	status_is 1
	output_regex_match "$msg"

	run_prog gpioctl -c "$sim0" request --output --push-pull --open-source 2
	status_is 1
	output_regex_match "$msg"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_input_and_output_mutually_exclusive() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --input --output 2
	status_is 1
	output_regex_match ".*--input and --output are mutually exclusive"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_drive_requires_output() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}
	local msg=".*--push-pull, --open-drain and --open-source are only available in output mode"

	run_prog gpioctl -c "$sim0" request --input --open-drain 2
	status_is 1
	output_regex_match "$msg"
	run_prog gpioctl -c "$sim0" request --open-drain 2
	status_is 1
	output_regex_match "$msg"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_edge_and_output_mutually_exclusive() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --output --rising-edge 2
	status_is 1
	output_regex_match ".*edge detection is only available in input mode"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_values_without_output_mode() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	# Without output mode there are no values, '=' is part of the name.
	run_prog gpioctl -c "$sim0" request 2=1
	status_is 1
	output_regex_match ".*cannot find line.*2=1.*"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_value_with_input_mode() {
	gpiosim_chip sim0 num_lines=8 line_name=2:foo

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --input foo=active
	status_is 1
	output_regex_match ".*cannot find line.*foo=active.*"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_partial_values_rejected() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	# values must be set for all lines or none
	run_prog gpioctl -c "$sim0" request --output 0=1 1
	status_is 1
	output_regex_match ".*if values are set, they must be set for all lines"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_too_many_lines() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}
	local args=()
	local i

	# Values are stored per argument: this used to overflow the config.
	for i in $(seq 600); do
		args+=(0=1)
	done

	run_prog gpioctl -c "$sim0" request --output "${args[@]}"
	status_is 1
	output_regex_match ".*can only handle up to 64 lines.*"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_line_names_with_equal_sign() {
	gpiosim_chip sim0 num_lines=8 line_name=2:a=b line_name=3:c

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	# Input mode: '=' is part of the name.
	run_prog gpioctl -c "$sim0" request a=b
	status_is 0
	output_is "request0"

	run_prog gpioctl release request0
	status_is 0

	# Output mode: the value follows the closing quote.
	run_prog gpioctl -c "$sim0" request --output '"a=b"=1' c=1
	status_is 0
	output_is "request0"
	gpiosim_check_value sim0 2 1
	gpiosim_check_value sim0 3 1

	run_prog gpioctl release request0
	status_is 0

	# An empty quoted id is not a line.
	run_prog gpioctl -c "$sim0" request --output '""=1'
	status_is 1

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_by_name_with_numeric_line_names() {
	gpiosim_chip sim0 num_lines=8 line_name=2:1 line_name=5:0

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --output 2=active
	status_is 0
	output_is "request0"
	run_prog gpioctl -c "$sim0" request --output 4=inactive
	status_is 0
	output_is "request1"
	run_prog gpioctl -c "$sim0" request --both-edges 5
	status_is 0
	output_is "request2"

	# "1" is the id of the second request...
	run_prog gpioctl get 1
	status_is 0
	output_is "inactive"

	# ...unless we say that it's a line name.
	run_prog gpioctl --by-name get 1
	status_is 0
	output_is "\"1\"=active"

	run_prog gpioctl --by-name set 1=inactive
	status_is 0
	gpiosim_check_value sim0 2 0
	gpiosim_check_value sim0 4 0

	# "0" is request0, an output request with no events to monitor.
	dut_run gpioctl --by-name monitor --banner "--format=%e %o" 0
	dut_regex_match "Monitoring.*"
	gpiosim_set_pull sim0 5 pull-up
	dut_regex_match "1 5"
	dut_kill
	dut_wait

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_chip_path_relative_to_client() {
	gpiosim_chip sim0 num_lines=8

	local sockpath dir

	sockpath=$(mktemp -u /tmp/gpioctl-test-XXXXXX)
	dir=$(mktemp -d /tmp/gpioctl-test-XXXXXX)
	ln -s "${GPIOSIM_CHIP_PATH[sim0]}" "$dir/mychip"

	# The server is spawned from a different directory than the one the
	# chip path is relative to.
	(cd / && gpioctl -p "$sockpath" ping)
	assertEquals "ping" "0" "$?"

	(cd "$dir" && gpioctl -p "$sockpath" -c ./mychip request 1 > /dev/null)
	assertEquals "request" "0" "$?"

	run_prog gpioctl -p "$sockpath" requests
	status_is 0
	output_regex_match ".*request0 .*offsets: \\[1\\].*"

	run_prog gpioctl -p "$sockpath" stop
	status_is 0

	rm -rf "$dir" "$sockpath.lock"
}

test_gpioctl_request_chip_path_too_long() {
	gpiosim_chip sim0 num_lines=8

	local dir

	dir=$(mktemp -d /tmp/gpioctl-test-XXXXXX)
	mkdir -p "$dir/$(printf 'd%.0s' $(seq 60))/$(printf 'e%.0s' $(seq 60))"
	dir="$dir/$(printf 'd%.0s' $(seq 60))/$(printf 'e%.0s' $(seq 60))"
	ln -s "${GPIOSIM_CHIP_PATH[sim0]}" "$dir/chip"

	# The path of the link is too long but the real path of the chip isn't.
	run_prog gpioctl -c "$dir/chip" request 1
	status_is 0
	output_is "request0"

	run_prog gpioctl stop
	status_is 0

	rm -rf "${dir%%/d*}"
}

test_gpioctl_request_debounce_requires_edge() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --debounce-period=10ms 2
	status_is 1
	output_regex_match ".*--debounce-period requires edge detection"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_clock_requires_edge() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --clock-realtime 2
	status_is 1
	output_regex_match ".*--clock-\* options require edge detection"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_clocks_mutually_exclusive() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --rising-edge --clock-realtime \
		--clock-monotonic 2
	status_is 1
	output_regex_match \
".*--clock-monotonic, --clock-realtime and --clock-hte are mutually exclusive"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_release_frees_line() {
	gpiosim_chip sim0 num_lines=8 line_name=2:foo

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request foo
	status_is 0

	run_prog gpioinfo --chip "$sim0" 2
	output_regex_match "$sim0 2\\s+\"foo\"\\s+input consumer=\"gpioctl\""

	run_prog gpioctl release request0
	status_is 0

	run_prog gpioctl requests
	output_is ""
	status_is 0

	run_prog gpioinfo --chip "$sim0" 2
	output_regex_match "$sim0 2\\s+\"foo\"\\s+input$"
	status_is 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_release_by_bare_id() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request 0
	status_is 0

	# the bare id is accepted in addition to the 'requestN' name
	run_prog gpioctl release 0
	status_is 0

	run_prog gpioctl requests
	output_is ""
	status_is 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_release_reuses_id() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request 0
	status_is 0
	run_prog gpioctl -c "$sim0" request 1
	status_is 0

	# free the lower id, the next request must reclaim it from the pool
	run_prog gpioctl release request0
	status_is 0

	run_prog gpioctl -c "$sim0" -C reuse request 2
	status_is 0

	run_prog gpioctl requests
	output_regex_match "request0 \\($sim0\\) consumer=\"reuse\" offsets: \\[2\\]"
	output_regex_match "request1 \\($sim0\\) consumer=\"gpioctl\" offsets: \\[1\\]"
	status_is 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_release_nonexistent() {
	# releasing an id the daemon doesn't hold is an error
	run_prog gpioctl release request5
	status_is 1
	output_regex_match ".*unable to release request 5:.*"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_release_invalid_name() {
	# a malformed request name is rejected by the client
	run_prog gpioctl release foobar
	status_is 1
	output_regex_match ".*invalid request name: 'foobar'"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_get_input_value() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	gpiosim_set_pull sim0 2 pull-up

	run_prog gpioctl -c "$sim0" request --input 2
	status_is 0

	run_prog gpioctl get request0
	status_is 0
	output_is "active"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_get_output_value() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --output 3=inactive
	status_is 0

	run_prog gpioctl get request0
	status_is 0
	output_is "inactive"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_get_multiple_values() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	gpiosim_set_pull sim0 1 pull-up
	gpiosim_set_pull sim0 3 pull-down

	run_prog gpioctl -c "$sim0" request --input 1 3
	status_is 0

	run_prog gpioctl get request0
	status_is 0
	output_is "active inactive"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_get_with_numeric_values() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	gpiosim_set_pull sim0 1 pull-up
	gpiosim_set_pull sim0 3 pull-down

	run_prog gpioctl -c "$sim0" request --input 1 3
	status_is 0

	run_prog gpioctl --numeric get request0
	status_is 0
	output_is "1 0"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_get_nonexistent_request() {
	run_prog gpioctl get request99
	status_is 1
	output_regex_match ".*unable to get line values for request 99:.*"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_get_bare_id() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	gpiosim_set_pull sim0 4 pull-up

	run_prog gpioctl -c "$sim0" request --input 4
	status_is 0

	run_prog gpioctl get 0
	status_is 0
	output_is "active"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_get_by_name_input() {
	gpiosim_chip sim0 num_lines=8 line_name=2:foo

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	gpiosim_set_pull sim0 2 pull-up

	run_prog gpioctl -c "$sim0" request --input 2
	status_is 0

	run_prog gpioctl get foo
	status_is 0
	output_is '"foo"=active'

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_get_by_name_output() {
	gpiosim_chip sim0 num_lines=8 line_name=5:bar

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --output 5=inactive
	status_is 0

	run_prog gpioctl get bar
	status_is 0
	output_is '"bar"=inactive'

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_get_by_name_nonexistent() {
	run_prog gpioctl get nosuchline
	status_is 1
	output_regex_match ".*no held request contains a line named.*"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_get_by_name_multiple() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo line_name=4:bar

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	gpiosim_set_pull sim0 1 pull-up
	gpiosim_set_pull sim0 4 pull-down

	run_prog gpioctl -c "$sim0" request --input 1 4
	status_is 0

	run_prog gpioctl get foo bar
	status_is 0
	output_is '"foo"=active "bar"=inactive'

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_get_by_name_with_numeric_values() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo line_name=4:bar

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	gpiosim_set_pull sim0 1 pull-up
	gpiosim_set_pull sim0 4 pull-down

	run_prog gpioctl -c "$sim0" request --input 1 4
	status_is 0

	run_prog gpioctl --numeric get foo bar
	status_is 0
	output_is "1 0"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_set_output_value() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	gpiosim_set_pull sim0 5 pull-up

	run_prog gpioctl -c "$sim0" request --output 5=inactive
	status_is 0

	gpiosim_check_value sim0 5 0

	run_prog gpioctl set request0 active
	status_is 0

	gpiosim_check_value sim0 5 1

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_set_multiple_values() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --output 1=inactive 2=inactive
	status_is 0

	gpiosim_check_value sim0 1 0
	gpiosim_check_value sim0 2 0

	run_prog gpioctl set request0 active inactive
	status_is 0

	gpiosim_check_value sim0 1 1
	gpiosim_check_value sim0 2 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_set_nonexistent_request() {
	run_prog gpioctl set request99 active
	status_is 1
	output_regex_match ".*unable to set line values for request 99:.*"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_set_wrong_number_of_values() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --output 0=inactive 1=inactive
	status_is 0

	# two lines but only one value
	run_prog gpioctl set request0 active
	status_is 1
	output_regex_match ".*unable to set line values for request 0:.*"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_set_verified_by_get() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --output 6=inactive
	status_is 0

	run_prog gpioctl get request0
	output_is "inactive"

	run_prog gpioctl set request0 active
	status_is 0

	run_prog gpioctl get request0
	output_is "active"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_set_by_name() {
	gpiosim_chip sim0 num_lines=8 line_name=3:baz

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --output 3=inactive
	status_is 0

	gpiosim_check_value sim0 3 0

	run_prog gpioctl set baz=active
	status_is 0

	gpiosim_check_value sim0 3 1

	run_prog gpioctl get baz
	status_is 0
	output_is '"baz"=active'

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_set_by_name_multiple() {
	gpiosim_chip sim0 num_lines=8 line_name=2:foo line_name=5:bar

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --output 2=inactive 5=inactive
	status_is 0

	gpiosim_check_value sim0 2 0
	gpiosim_check_value sim0 5 0

	run_prog gpioctl set foo=active bar=active
	status_is 0

	gpiosim_check_value sim0 2 1
	gpiosim_check_value sim0 5 1

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_set_by_name_wrong_name() {
	run_prog gpioctl set nosuchline=active
	status_is 1
	output_regex_match ".*no held request contains a line named.*"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_set_subset_by_offset() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --output 0=inactive 1=inactive 2=inactive 3=inactive
	status_is 0

	gpiosim_check_value sim0 0 0
	gpiosim_check_value sim0 1 0
	gpiosim_check_value sim0 2 0
	gpiosim_check_value sim0 3 0

	run_prog gpioctl set request0 0=active 3=active
	status_is 0

	gpiosim_check_value sim0 0 1
	gpiosim_check_value sim0 1 0
	gpiosim_check_value sim0 2 0
	gpiosim_check_value sim0 3 1

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_set_quoted_line_names() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo line_name=2:a=b line_name=4:0

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --output 0=inactive 1=inactive 2=inactive 4=inactive
	status_is 0

	run_prog gpioctl set '"foo"=active'
	status_is 0
	gpiosim_check_value sim0 1 1

	# The '=' in the name must not be taken for the separator.
	run_prog gpioctl set '"a=b"=active'
	status_is 0
	gpiosim_check_value sim0 2 1

	# A quoted number is a name, not an offset: line 4 is named "0".
	run_prog gpioctl set '"0"=active'
	status_is 0
	gpiosim_check_value sim0 4 1
	gpiosim_check_value sim0 0 0

	run_prog gpioctl set 0=active
	status_is 0
	gpiosim_check_value sim0 0 1

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_set_empty_line_ids() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --output 0=inactive
	status_is 0

	run_prog gpioctl set =active
	status_is 1
	output_regex_match ".*invalid line value: '=active'.*"

	run_prog gpioctl set '""=active'
	status_is 1
	output_regex_match ".*invalid line value: '\"\"=active'.*"

	gpiosim_check_value sim0 0 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioset_empty_line_ids() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioset --chip "$sim0" =1
	status_is 1
	output_regex_match ".*invalid line value: '=1'.*"

	run_prog gpioset --chip "$sim0" '""=1'
	status_is 1
	output_regex_match ".*invalid line value: '\"\"=1'.*"
}

test_gpioset_quoted_line_name_with_equal_sign() {
	gpiosim_chip sim0 num_lines=8 line_name=2:a=b

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	dut_run gpioset --chip "$sim0" '"a=b"=1'
	gpiosim_check_value sim0 2 1
	dut_kill
}

test_gpioctl_too_many_lines_by_name() {
	gpiosim_chip sim0 num_lines=4 line_name=1:foo

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}
	local names=()
	local i

	run_prog gpioctl -c "$sim0" request --output foo=inactive
	status_is 0

	# The same line can be given many times. 64 are fine, 65 are too many.
	for i in $(seq 64); do
		names+=(foo)
	done

	run_prog gpioctl get "${names[@]}"
	status_is 0

	run_prog gpioctl get "${names[@]}" foo
	status_is 1
	output_regex_match ".*can only handle up to 64 lines.*"

	names=()
	for i in $(seq 65); do
		names+=(foo=active)
	done

	run_prog gpioctl set "${names[@]}"
	status_is 1
	output_regex_match ".*can only handle up to 64 lines.*"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_set_mixed_positional_and_offset_rejected() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --output 0=inactive 1=inactive
	status_is 0

	run_prog gpioctl set request0 active 1=inactive
	status_is 1

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_set_malformed_offsets() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}
	local arg

	run_prog gpioctl -c "$sim0" request --output 2=inactive
	status_is 0

	# none of these must be taken for offset 2
	for arg in " 2=1" "+2=1" "=1"
	do
		run_prog gpioctl set request0 "$arg"

		assertContains "$output" "invalid offset in '$arg'"
		status_is 1
	done

	gpiosim_check_value sim0 2 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_get_by_name_multi_request() {
	gpiosim_chip sim0 num_lines=8 line_name=2:foo
	gpiosim_chip sim1 num_lines=8 line_name=5:bar

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}
	local sim1=${GPIOSIM_CHIP_NAME[sim1]}

	gpiosim_set_pull sim0 2 pull-up
	gpiosim_set_pull sim1 5 pull-down

	run_prog gpioctl -c "$sim0" request --input 2
	status_is 0

	run_prog gpioctl -c "$sim1" request --input 5
	status_is 0

	run_prog gpioctl get foo bar
	status_is 0
	output_is '"foo"=active "bar"=inactive'

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_get_by_name_unquoted() {
	gpiosim_chip sim0 num_lines=8 line_name=2:foo line_name=5:bar

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	gpiosim_set_pull sim0 2 pull-up
	gpiosim_set_pull sim0 5 pull-down

	run_prog gpioctl -c "$sim0" request --input 2 5
	status_is 0

	run_prog gpioctl --unquoted get foo bar
	status_is 0
	output_is 'foo=active bar=inactive'

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_set_by_name_multi_request() {
	gpiosim_chip sim0 num_lines=8 line_name=2:foo
	gpiosim_chip sim1 num_lines=8 line_name=5:bar

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}
	local sim1=${GPIOSIM_CHIP_NAME[sim1]}

	run_prog gpioctl -c "$sim0" request --output 2=inactive
	status_is 0

	run_prog gpioctl -c "$sim1" request --output 5=inactive
	status_is 0

	gpiosim_check_value sim0 2 0
	gpiosim_check_value sim1 5 0

	run_prog gpioctl set foo=active bar=active
	status_is 0

	gpiosim_check_value sim0 2 1
	gpiosim_check_value sim1 5 1

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_monitor_rising_edge() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	gpiosim_set_pull sim0 3 pull-down

	run_prog gpioctl -c "$sim0" request --rising-edge 3
	status_is 0

	dut_run gpioctl monitor --banner request0
	dut_regex_match "Monitoring request0.*"

	gpiosim_set_pull sim0 3 pull-down
	gpiosim_set_pull sim0 3 pull-up
	gpiosim_set_pull sim0 3 pull-down
	dut_regex_match "[0-9]+\.[0-9]+\\s+rising\\s+$sim0 3"
	assert_fail dut_readable

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_monitor_falling_edge() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	gpiosim_set_pull sim0 3 pull-up

	run_prog gpioctl -c "$sim0" request --falling-edge 3
	status_is 0

	dut_run gpioctl monitor --banner request0
	dut_regex_match "Monitoring request0.*"

	gpiosim_set_pull sim0 3 pull-up
	gpiosim_set_pull sim0 3 pull-down
	gpiosim_set_pull sim0 3 pull-up
	dut_regex_match "[0-9]+\.[0-9]+\\s+falling\\s+$sim0 3"
	assert_fail dut_readable

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_monitor_both_edges() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --both-edges 4
	status_is 0

	dut_run gpioctl monitor --banner request0
	dut_regex_match "Monitoring request0.*"

	gpiosim_set_pull sim0 4 pull-up
	dut_regex_match "[0-9]+\.[0-9]+\\s+rising\\s+$sim0 4"

	gpiosim_set_pull sim0 4 pull-down
	dut_regex_match "[0-9]+\.[0-9]+\\s+falling\\s+$sim0 4"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_monitor_num_events() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --both-edges 2
	status_is 0

	dut_run gpioctl monitor --banner --num-events=2 request0
	dut_regex_match "Monitoring request0.*"

	gpiosim_set_pull sim0 2 pull-up
	dut_regex_match "[0-9]+\.[0-9]+\\s+rising\\s+$sim0 2"

	gpiosim_set_pull sim0 2 pull-down
	dut_regex_match "[0-9]+\.[0-9]+\\s+falling\\s+$sim0 2"

	# monitor exits after 2 events
	dut_wait
	status_is 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_monitor_by_line_name() {
	gpiosim_chip sim0 num_lines=8 line_name=3:foo

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	gpiosim_set_pull sim0 3 pull-down

	run_prog gpioctl -c "$sim0" request --rising-edge 3
	status_is 0

	dut_run gpioctl monitor --banner foo
	dut_regex_match "Monitoring request0.*"

	gpiosim_set_pull sim0 3 pull-down
	gpiosim_set_pull sim0 3 pull-up
	dut_regex_match "[0-9]+\.[0-9]+\\s+rising\\s+$sim0 3 \"foo\""
	assert_fail dut_readable

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_monitor_by_line_name_filtered() {
	gpiosim_chip sim0 num_lines=8 line_name=3:foo line_name=5:bar

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --both-edges 3 5
	status_is 0

	# monitor only foo (offset 3); bar (offset 5) events must be suppressed
	dut_run gpioctl monitor --banner foo
	dut_regex_match "Monitoring request0.*"

	# trigger bar first - should be silently dropped
	gpiosim_set_pull sim0 5 pull-up

	# trigger foo - should appear
	gpiosim_set_pull sim0 3 pull-up
	dut_regex_match "[0-9]+\.[0-9]+\\s+rising\\s+$sim0 3 \"foo\""
	assert_fail dut_readable

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_monitor_initial_state_bare_id() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	gpiosim_set_pull sim0 3 pull-up

	run_prog gpioctl -c "$sim0" request --both-edges 3
	status_is 0

	dut_run gpioctl monitor --banner --initial-state request0
	dut_regex_match "active"

	dut_regex_match "Monitoring request0.*"

	gpiosim_set_pull sim0 3 pull-down
	dut_regex_match "[0-9]+\.[0-9]+\\s+falling\\s+$sim0 3"
	assert_fail dut_readable

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_monitor_initial_state_by_name() {
	gpiosim_chip sim0 num_lines=8 line_name=3:foo

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	gpiosim_set_pull sim0 3 pull-down

	run_prog gpioctl -c "$sim0" request --both-edges 3
	status_is 0

	dut_run gpioctl monitor --banner --initial-state foo
	dut_regex_match '"foo"=inactive'

	dut_regex_match "Monitoring request0.*"

	gpiosim_set_pull sim0 3 pull-up
	dut_regex_match "[0-9]+\.[0-9]+\\s+rising\\s+$sim0 3"
	assert_fail dut_readable

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_monitor_initial_state_numeric() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	gpiosim_set_pull sim0 3 pull-up

	run_prog gpioctl -c "$sim0" request --both-edges 3
	status_is 0

	dut_run gpioctl --numeric monitor --banner --initial-state request0
	dut_regex_match "^1$"

	dut_regex_match "Monitoring request0.*"

	gpiosim_set_pull sim0 3 pull-down
	dut_regex_match "[0-9]+\.[0-9]+\\s+falling\\s+$sim0 3"
	assert_fail dut_readable

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_monitor_default_output_unquoted() {
	gpiosim_chip sim0 num_lines=8 line_name=3:foo

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --rising-edge 3
	status_is 0

	dut_run gpioctl --unquoted monitor --banner request0
	dut_regex_match "Monitoring request0.*"

	gpiosim_set_pull sim0 3 pull-down
	gpiosim_set_pull sim0 3 pull-up
	dut_regex_match "[0-9]+\.[0-9]+\\s+rising\\s+$sim0 3 foo"
	assert_fail dut_readable

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_monitor_format_event_type_offset() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --rising-edge 3
	status_is 0

	dut_run gpioctl monitor --banner "--format=%e %o" request0
	dut_regex_match "Monitoring request0.*"

	gpiosim_set_pull sim0 3 pull-down
	gpiosim_set_pull sim0 3 pull-up
	dut_read
	output_is "1 3"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_monitor_format_edge_string() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --both-edges 4
	status_is 0

	dut_run gpioctl monitor --banner "--format=%E" request0
	dut_regex_match "Monitoring request0.*"

	gpiosim_set_pull sim0 4 pull-up
	dut_read
	output_is "rising"

	gpiosim_set_pull sim0 4 pull-down
	dut_read
	output_is "falling"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_monitor_format_line_name() {
	gpiosim_chip sim0 num_lines=8 line_name=3:foo

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --both-edges 3
	status_is 0

	dut_run gpioctl monitor --banner "--format=%l %o" request0
	dut_regex_match "Monitoring request0.*"

	gpiosim_set_pull sim0 3 pull-up
	dut_read
	output_is "foo 3"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_monitor_format_line_name_unnamed() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --both-edges 4
	status_is 0

	dut_run gpioctl monitor --banner "--format=%l %o" request0
	dut_regex_match "Monitoring request0.*"

	gpiosim_set_pull sim0 4 pull-up
	dut_read
	output_is "unnamed 4"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_monitor_format_chip_name() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --both-edges 2
	status_is 0

	dut_run gpioctl monitor --banner "--format=%c %o" request0
	dut_regex_match "Monitoring request0.*"

	gpiosim_set_pull sim0 2 pull-up
	dut_read
	output_is "$sim0 2"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_monitor_format_line_chip_by_line_name() {
	gpiosim_chip sim0 num_lines=8 line_name=3:foo line_name=5:bar

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --both-edges 3 5
	status_is 0

	dut_run gpioctl monitor --banner "--format=%c %l %o" bar
	dut_regex_match "Monitoring request0.*"

	gpiosim_set_pull sim0 5 pull-up
	dut_read
	output_is "$sim0 bar 5"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_monitor_format_seconds_timestamp() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --rising-edge 2
	status_is 0

	dut_run gpioctl monitor --banner "--format=%S" request0
	dut_regex_match "Monitoring request0.*"

	gpiosim_set_pull sim0 2 pull-down
	gpiosim_set_pull sim0 2 pull-up
	dut_regex_match "[0-9]+\.[0-9]+"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_monitor_localtime() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --rising-edge 5
	status_is 0

	dut_run gpioctl monitor --banner --localtime request0
	dut_regex_match "Monitoring request0.*"

	gpiosim_set_pull sim0 5 pull-down
	gpiosim_set_pull sim0 5 pull-up
	dut_regex_match "[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}\.[0-9]+\s+rising\s+$sim0 5"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_monitor_utc() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --rising-edge 6
	status_is 0

	dut_run gpioctl monitor --banner --utc request0
	dut_regex_match "Monitoring request0.*"

	gpiosim_set_pull sim0 6 pull-down
	gpiosim_set_pull sim0 6 pull-up
	dut_regex_match "[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}\.[0-9]+Z\s+rising\s+$sim0 6"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_monitor_nonexistent_request() {
	run_prog gpioctl monitor request99
	status_is 1
	output_regex_match ".*unable to monitor request 99:.*"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_stop_releases_lines() {
	gpiosim_chip sim0 num_lines=8 line_name=2:foo

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request foo
	status_is 0

	run_prog gpioinfo --chip "$sim0" 2
	output_regex_match "$sim0 2\\s+\"foo\"\\s+input consumer=\"gpioctl\""

	# stopping the daemon releases all the lines it held
	run_prog gpioctl stop
	status_is 0

	run_prog gpioinfo --chip "$sim0" 2
	output_regex_match "$sim0 2\\s+\"foo\"\\s+input$"
	status_is 0
}

test_gpioctl_requests_empty() {
	run_prog gpioctl requests
	status_is 0
	output_is ""

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_requests_lists_request() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" -C lister request 0 1 2 3
	status_is 0

	run_prog gpioctl requests
	output_regex_match \
"request0 \\($sim0\\) consumer=\"lister\" offsets: \\[0, 1, 2, 3\\]"
	status_is 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_requests_multiple_requests() {
	gpiosim_chip sim0 num_lines=8
	gpiosim_chip sim1 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}
	local sim1=${GPIOSIM_CHIP_NAME[sim1]}

	# each request gets the lowest free id from the pool
	run_prog gpioctl -c "$sim0" request 0
	status_is 0

	run_prog gpioctl -c "$sim1" request 1
	status_is 0

	run_prog gpioctl requests
	output_regex_match "request0 \\($sim0\\) consumer=\"gpioctl\" offsets: \\[0\\]"
	output_regex_match "request1 \\($sim1\\) consumer=\"gpioctl\" offsets: \\[1\\]"
	status_is 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_requests_unquoted() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" -C lister request 0 1
	status_is 0

	run_prog gpioctl --unquoted requests
	output_regex_match \
"request0 \\($sim0\\) consumer=lister offsets: \\[0, 1\\]"
	status_is 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_socket_path() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}
	local sockpath

	sockpath=$(mktemp -u /tmp/gpioctl-test-XXXXXX)

	run_prog gpioctl -p "$sockpath" -c "$sim0" request 2
	status_is 0

	run_prog gpioinfo --chip "$sim0" 2
	output_regex_match "$sim0 2\\s+unnamed\\s+input consumer=\"gpioctl\""
	status_is 0

	run_prog gpioctl -p "$sockpath" stop
	status_is 0

	# verify file was cleaned up (filesystem socket)
	assert_fail test -e "$sockpath"

	rm -f "$sockpath.lock"
}

test_gpioctl_socket_path_isolates_daemons() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}
	local sockA sockB

	sockA=$(mktemp -u /tmp/gpioctl-test-XXXXXX)
	sockB=$(mktemp -u /tmp/gpioctl-test-XXXXXX)

	# two separate daemons on different sockets
	run_prog gpioctl -p "$sockA" -c "$sim0" request 0
	status_is 0

	run_prog gpioctl -p "$sockB" -c "$sim0" request 1
	status_is 0

	run_prog gpioinfo --chip "$sim0" 0
	output_regex_match "$sim0 0\\s+unnamed\\s+input consumer=\"gpioctl\""
	run_prog gpioinfo --chip "$sim0" 1
	output_regex_match "$sim0 1\\s+unnamed\\s+input consumer=\"gpioctl\""

	run_prog gpioctl -p "$sockA" stop
	status_is 0

	# sockB daemon still alive, line 1 still held
	run_prog gpioinfo --chip "$sim0" 1
	output_regex_match "$sim0 1\\s+unnamed\\s+input consumer=\"gpioctl\""

	run_prog gpioctl -p "$sockB" stop
	status_is 0

	rm -f "$sockA.lock" "$sockB.lock"
}

test_gpioctl_reconfigure_input_to_output() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --input 2
	status_is 0

	run_prog gpioinfo --chip "$sim0" 2
	output_regex_match "$sim0 2\\s+unnamed\\s+input consumer=\"gpioctl\""

	run_prog gpioctl reconfigure request0 --output 2=active
	status_is 0

	run_prog gpioinfo --chip "$sim0" 2
	output_regex_match "$sim0 2\\s+unnamed\\s+output consumer=\"gpioctl\""
	gpiosim_check_value sim0 2 1

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_reconfigure_output_to_input() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --output 3=active
	status_is 0

	run_prog gpioinfo --chip "$sim0" 3
	output_regex_match "$sim0 3\\s+unnamed\\s+output consumer=\"gpioctl\""

	run_prog gpioctl reconfigure request0 --input
	status_is 0

	run_prog gpioinfo --chip "$sim0" 3
	output_regex_match "$sim0 3\\s+unnamed\\s+input consumer=\"gpioctl\""

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_reconfigure_add_bias() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --input 4
	status_is 0

	run_prog gpioinfo --chip "$sim0" 4
	output_regex_match "$sim0 4\\s+unnamed\\s+input consumer=\"gpioctl\""

	run_prog gpioctl reconfigure request0 --pull-up
	status_is 0

	run_prog gpioinfo --chip "$sim0" 4
	output_regex_match "$sim0 4\\s+unnamed\\s+input bias=pull-up consumer=\"gpioctl\""

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_reconfigure_add_edge_detection() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --input 5
	status_is 0

	run_prog gpioinfo --chip "$sim0" 5
	output_regex_match "$sim0 5\\s+unnamed\\s+input consumer=\"gpioctl\""

	run_prog gpioctl reconfigure request0 --rising-edge
	status_is 0

	run_prog gpioinfo --chip "$sim0" 5
	output_regex_match \
		"$sim0 5\\s+unnamed\\s+input edges=rising consumer=\"gpioctl\""

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_reconfigure_output_value() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --output 6=inactive
	status_is 0

	gpiosim_check_value sim0 6 0

	run_prog gpioctl reconfigure request0 --output 6=active
	status_is 0

	gpiosim_check_value sim0 6 1

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_reconfigure_values_for_all_lines() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --output 1=inactive 2=inactive 3=inactive
	status_is 0

	# Positional values follow the order of the request.
	run_prog gpioctl reconfigure request0 --output 1 0 1
	status_is 0
	gpiosim_check_value sim0 1 1
	gpiosim_check_value sim0 2 0
	gpiosim_check_value sim0 3 1

	# line=value pairs may come in any order.
	run_prog gpioctl reconfigure request0 --output 3=0 1=0 2=1
	status_is 0
	gpiosim_check_value sim0 1 0
	gpiosim_check_value sim0 2 1
	gpiosim_check_value sim0 3 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_reconfigure_values_for_subset_of_lines() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --output 1=inactive 2=inactive 3=inactive
	status_is 0

	run_prog gpioctl reconfigure request0 --output 1=1 2=1
	status_is 1
	output_regex_match ".*values must be specified for all 3 lines of request 0.*"

	run_prog gpioctl reconfigure request0 --output 1
	status_is 1
	output_regex_match ".*values must be specified for all 3 lines of request 0.*"

	# Nothing must have changed.
	gpiosim_check_value sim0 1 0
	gpiosim_check_value sim0 2 0
	gpiosim_check_value sim0 3 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_reconfigure_values_for_too_many_lines() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --output 1=inactive 2=inactive
	status_is 0

	run_prog gpioctl reconfigure request0 --output 1=1 2=1 3=1
	status_is 1
	output_regex_match ".*values must be specified for all 2 lines of request 0.*"

	run_prog gpioctl reconfigure request0 --output 1 1 1
	status_is 1
	output_regex_match ".*values must be specified for all 2 lines of request 0.*"

	gpiosim_check_value sim0 1 0
	gpiosim_check_value sim0 2 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_reconfigure_values_for_wrong_lines() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --output 1=inactive 2=inactive
	status_is 0

	run_prog gpioctl reconfigure request0 --output 1=1 3=1
	status_is 1
	output_regex_match ".*no line '3' in request 0.*"

	run_prog gpioctl reconfigure request0 --output 1=1 1=0
	status_is 1
	output_regex_match ".*line '1' specified more than once.*"

	# offsets must not be preceded by blanks or signs
	run_prog gpioctl reconfigure request0 --output " 1=1" 2=1
	status_is 1
	assertContains "$output" "no line ' 1' in request 0"

	run_prog gpioctl reconfigure request0 --output +1=1 2=1
	status_is 1
	assertContains "$output" "no line '+1' in request 0"

	run_prog gpioctl reconfigure request0 --output 1=1 0
	status_is 1
	output_regex_match ".*cannot mix positional values and line=value pairs.*"

	gpiosim_check_value sim0 1 0
	gpiosim_check_value sim0 2 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_reconfigure_values_by_name() {
	gpiosim_chip sim0 num_lines=8 line_name=1:foo line_name=3:bar line_name=5:xyz

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --output foo=inactive bar=inactive xyz=inactive
	status_is 0

	# Names and offsets can be mixed, in any order.
	run_prog gpioctl reconfigure request0 --output xyz=1 foo=0 3=1
	status_is 0
	gpiosim_check_value sim0 1 0
	gpiosim_check_value sim0 3 1
	gpiosim_check_value sim0 5 1

	run_prog gpioctl reconfigure request0 --output foo=1 bar=0 xyz=0
	status_is 0
	gpiosim_check_value sim0 1 1
	gpiosim_check_value sim0 3 0
	gpiosim_check_value sim0 5 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_request_ids_are_plain_numbers() {
	local id

	# strtoul() takes these for 0.
	for id in -0 +0 " 0" request-0 "request 0" -18446744073709551615; do
		run_prog gpioctl release -- "$id"
		status_is 1
		output_regex_match ".*invalid request name.*"
	done
}

test_gpioctl_reconfigure_requires_direction() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --output 1=active
	status_is 0

	# Nothing would change as the direction is left as is.
	run_prog gpioctl reconfigure request0 --active-low
	status_is 1
	output_regex_match ".*direction must be specified.*"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_reconfigure_values_in_input_mode() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --output 1=inactive 2=inactive
	status_is 0

	run_prog gpioctl reconfigure request0 --input 1=1 2=1
	status_is 1
	output_regex_match ".*output values can only be set in output mode.*"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_reconfigure_output_without_values() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --output 1=active 2=active
	status_is 0
	gpiosim_check_value sim0 1 1
	gpiosim_check_value sim0 2 1

	# Like gpiocli: no values means the default value, inactive.
	run_prog gpioctl reconfigure request0 --output
	status_is 0
	gpiosim_check_value sim0 1 0
	gpiosim_check_value sim0 2 0

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_reconfigure_nonexistent() {
	run_prog gpioctl reconfigure request99 --input
	status_is 1
	output_regex_match ".*unable to reconfigure request 99:.*"

	run_prog gpioctl stop
	status_is 0
}

# Wait for a server started in the background to listen on the socket at $1.
# Don't use ping for that: it would spawn a server of its own if it came
# first and the test would then run against it.
gpioctl_wait_for_server() {
	local i

	for i in $(seq 20); do
		gpioctl-test-helper hold "$1" 0 > /dev/null 2>&1 && return 0
		sleep 0.1
	done

	return 1
}

gpioctl_debug_setup() {
	SOCKPATH=$(mktemp -u /tmp/gpioctl-test-XXXXXX)

	gpioctl -p "$SOCKPATH" debug > "$SOCKPATH.log" 2>&1 &
	DEBUG_PID=$!

	gpioctl_wait_for_server "$SOCKPATH"
}

gpioctl_debug_teardown() {
	kill "$DEBUG_PID" 2>/dev/null
	wait "$DEBUG_PID" 2>/dev/null
	rm -f "$SOCKPATH" "$SOCKPATH.lock" "$SOCKPATH.log"
}

test_gpioctl_requests_many() {
	gpiosim_chip sim0 num_lines=64

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}
	local i

	for i in $(seq 0 63); do
		gpioctl -c "$sim0" request "$i" > /dev/null || fail "request $i failed"
	done

	run_prog gpioctl requests
	status_is 0
	num_lines_is 64
	output_regex_match ".*request63 .*"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_monitor_short_format_option() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	run_prog gpioctl -c "$sim0" request --rising-edge 3
	status_is 0

	dut_run gpioctl monitor --banner -F "%e %o" request0
	dut_regex_match "Monitoring request0.*"

	gpiosim_set_pull sim0 3 pull-down
	gpiosim_set_pull sim0 3 pull-up
	dut_read
	output_is "1 3"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_monitor_chip_removed() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}
	local out="$SHUNIT_TMPDIR/monitor-out" pid i ticks

	run_prog gpioctl -c "$sim0" request --both-edges 3
	status_is 0

	gpioctl monitor --banner request0 > "$out" 2>&1 &
	pid=$!

	for i in $(seq 20); do
		grep -q "Monitoring request0" "$out" && break
		sleep 0.1
	done

	gpiosim_chip_disable sim0

	# The monitor is told that it's been dropped.
	for i in $(seq 50); do
		kill -0 "$pid" 2> /dev/null || break
		sleep 0.1
	done

	if kill -0 "$pid" 2> /dev/null; then
		kill "$pid"
		fail "the monitor was not dropped"
	fi
	wait "$pid"
	assertNotEquals "monitor should have failed" "0" "$?"

	# And the server doesn't spin on the dead descriptor: it used up
	# next to no CPU time.
	sleep 2
	ticks=$(awk '{ print $14 + $15 }' "/proc/$(pgrep -n -x 'gpioctl server')/stat")
	assertTrue "server spins ($ticks ticks)" "[ $ticks -lt 10 ]"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_monitor_client_not_reading_is_dropped() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}
	local out="$SHUNIT_TMPDIR/monitor-out" pid i

	run_prog gpioctl -c "$sim0" request --both-edges 3
	status_is 0

	gpioctl monitor --banner request0 > "$out" 2>&1 &
	pid=$!

	for i in $(seq 20); do
		grep -q "Monitoring request0" "$out" && break
		sleep 0.1
	done

	# A client that doesn't read fills up its socket buffer after a few
	# hundred events. Produce many more than that.
	kill -STOP "$pid"

	for i in $(seq 2000); do
		gpiosim_set_pull sim0 3 pull-down
		gpiosim_set_pull sim0 3 pull-up
	done

	# The server must carry on and keep the request.
	run_prog gpioctl ping
	status_is 0
	run_prog gpioctl requests
	status_is 0
	output_regex_match ".*request0 .*offsets: \\[3\\].*"

	# The client was dropped: once it reads again, it runs out of events
	# without having received them all and exits with an error.
	kill -CONT "$pid"

	for i in $(seq 50); do
		kill -0 "$pid" 2> /dev/null || break
		sleep 0.1
	done

	if kill -0 "$pid" 2> /dev/null; then
		kill "$pid"
		fail "the monitor was not dropped"
	fi

	wait "$pid"
	assertEquals "monitor exit status" 1 $?
	grep -q "server disconnected unexpectedly" "$out" ||
		fail "no error reported by the dropped monitor"

	# Monitoring works again afterwards. Events the server hadn't read yet
	# are still queued for the request and get replayed first.
	dut_run gpioctl monitor --banner "--format=%e %o" request0
	dut_regex_match "Monitoring request0.*"
	dut_read
	gpiosim_set_pull sim0 3 pull-down
	dut_read
	output_is "2 3"

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_socket_path_stale_socket() {
	local sockpath

	sockpath=$(mktemp -u /tmp/gpioctl-test-XXXXXX)

	# A server killed hard leaves its socket behind.
	gpioctl -p "$sockpath" debug > /dev/null 2>&1 &
	local pid=$!

	gpioctl_wait_for_server "$sockpath"

	kill -9 "$pid"
	wait "$pid" 2>/dev/null

	run_prog gpioctl -p "$sockpath" ping
	status_is 0

	run_prog gpioctl -p "$sockpath" stop
	status_is 0

	rm -f "$sockpath" "$sockpath.lock"
}

test_gpioctl_socket_path_not_a_socket() {
	local sockpath

	sockpath=$(mktemp /tmp/gpioctl-test-XXXXXX)

	# Only stale sockets may be removed, never other files.
	run_prog gpioctl -p "$sockpath" ping
	status_is 1
	test -e "$sockpath" || fail "regular file was removed"

	rm -f "$sockpath" "$sockpath.lock"
}

test_gpioctl_concurrent_first_use() {
	gpiosim_chip sim0 num_lines=16

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}
	local sockpath pids=() i

	sockpath=$(mktemp -u /tmp/gpioctl-test-XXXXXX)

	# All clients race to start the server, they must end up sharing one.
	for i in $(seq 0 9); do
		gpioctl -p "$sockpath" -c "$sim0" request "$i" > /dev/null 2>&1 &
		pids+=($!)
	done

	for i in "${pids[@]}"; do
		wait "$i" || fail "a client failed to request its line"
	done

	run_prog gpioctl -p "$sockpath" requests
	status_is 0
	num_lines_is 10

	run_prog gpioctl -p "$sockpath" stop
	status_is 0

	rm -f "$sockpath" "$sockpath.lock"
}

test_gpioctl_monitor_slow_client_keeps_events() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}
	local out="$SHUNIT_TMPDIR/monitor-keep" pid count base i pull

	run_prog gpioctl -c "$sim0" request --both-edges 3
	status_is 0

	if ! base=$(gpiosim_irq_count 3)
	then
		fail "unable to read the interrupt count"
		return
	fi

	gpioctl monitor --banner "--format=%e %o" request0 > "$out" 2>&1 &
	pid=$!

	for i in $(seq 20); do
		grep -q "Monitoring request0" "$out" && break
		sleep 0.1
	done

	# This many events used to overflow the socket buffer and get the
	# monitor dropped. Now they fit.
	kill -STOP "$pid"
	for i in $(seq 100); do
		pull=pull-down
		[ $((i % 2)) -eq 1 ] && pull=pull-up

		gpiosim_set_pull sim0 3 "$pull"
		if ! gpiosim_wait_irq_count 3 $((base + i))
		then
			fail "no interrupt for edge $i"
			break
		fi
	done
	kill -CONT "$pid"

	for i in $(seq 50); do
		count=$(grep -c ' 3$' "$out")
		[ "$count" -ge 100 ] && break
		sleep 0.1
	done

	kill -0 "$pid" 2> /dev/null || fail "the monitor was dropped"
	assertEquals "events delivered" 100 "$count"

	kill "$pid" 2> /dev/null
	wait "$pid" 2> /dev/null

	run_prog gpioctl stop
	status_is 0
}

test_gpioctl_server_does_not_inherit_client_state() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}
	local sockpath dir pid

	sockpath=$(mktemp -u /tmp/gpioctl-test-XXXXXX)
	dir=$(mktemp -d /tmp/gpioctl-test-XXXXXX)

	# The client has an extra file open and runs in a directory of its own.
	(cd "$dir" && gpioctl -p "$sockpath" -c "$sim0" request 1 9> "$dir/file" > /dev/null)

	pid=$(pgrep -n -x "gpioctl server")

	assertEquals "daemon cwd" "/" "$(readlink "/proc/$pid/cwd")"
	ls -l "/proc/$pid/fd" | grep -q "$dir/file"
	assertNotEquals "the daemon inherited the file" "0" "$?"

	run_prog gpioctl -p "$sockpath" stop
	status_is 0

	rm -rf "$dir" "$sockpath.lock"
}

test_gpioctl_relative_socket_path() {
	local dir

	dir=$(mktemp -d /tmp/gpioctl-test-XXXXXX)

	# The server changes its directory but must keep using the same socket.
	(cd "$dir" && gpioctl -p ./sock ping)
	assertEquals "ping" "0" "$?"
	(cd "$dir" && gpioctl -p sock ping)
	assertEquals "ping again" "0" "$?"
	(cd "$dir" && gpioctl -p ./sock stop)
	assertEquals "stop" "0" "$?"

	rm -rf "$dir"
}

test_gpioctl_socket_path_too_long() {
	run_prog gpioctl -p "/tmp/$(printf 'x%.0s' $(seq 120))" ping
	status_is 1
	output_regex_match ".*socket path is too long.*"
}

test_gpioctl_sub_commands_reject_arguments() {
	local sub

	for sub in debug ping stop; do
		run_prog gpioctl "$sub" --socket-path /tmp/gpioctl-test-nonexistent
		status_is 1
		output_regex_match ".*unexpected argument for '$sub': '--socket-path'.*"
	done
}

test_gpioctl_works_with_closed_standard_descriptors() {
	local sockpath

	sockpath=$(mktemp -u /tmp/gpioctl-test-XXXXXX)

	# The server must not mistake its descriptors for the standard ones.
	gpioctl -p "$sockpath" ping <&- >&- 2>&-
	assertEquals "ping" "0" "$?"

	gpioctl -p "$sockpath" stop <&- >&- 2>&-
	assertEquals "stop" "0" "$?"

	rm -f "$sockpath.lock"
}

test_gpioctl_server_out_of_descriptors() {
	local sockpath pid ticks a b i

	sockpath=$(mktemp -u /tmp/gpioctl-test-XXXXXX)

	bash -c "ulimit -n 12; exec gpioctl -p $sockpath debug" > /dev/null 2>&1 &
	pid=$!

	gpioctl_wait_for_server "$sockpath"

	# More clients than the server has descriptors for.
	for i in $(seq 20); do
		gpioctl-test-helper hold "$sockpath" 4 &
	done

	sleep 1
	a=$(awk '{ print $14 + $15 }' "/proc/$pid/stat")
	sleep 2
	b=$(awk '{ print $14 + $15 }' "/proc/$pid/stat")
	ticks=$((b - a))

	# Used to spin on the connections it could not accept.
	assertTrue "server spins ($ticks ticks)" "[ $ticks -lt 10 ]"

	wait %2 2> /dev/null
	kill "$pid" 2> /dev/null
	wait "$pid" 2> /dev/null
	rm -f "$sockpath" "$sockpath.lock"
}

test_gpioctl_server_disconnects_on_short_message() {
	gpioctl_debug_setup

	gpioctl-test-helper zero-msg "$SOCKPATH" 1
	run_prog grep -c "Invalid message received from client" "$SOCKPATH.log"
	output_is "1"

	run_prog gpioctl -p "$SOCKPATH" ping
	status_is 0

	gpioctl_debug_teardown
}

test_gpioctl_server_disconnects_on_long_message() {
	gpioctl_debug_setup

	gpioctl-test-helper zero-msg "$SOCKPATH" 100000
	run_prog grep -c "Invalid message received from client" "$SOCKPATH.log"
	output_is "1"

	run_prog gpioctl -p "$SOCKPATH" ping
	status_is 0

	gpioctl_debug_teardown
}

test_gpioctl_server_disconnects_on_unknown_type() {
	gpioctl_debug_setup

	# All-zero 4-byte message: type field = 0 = MSG_TYPE_OK, which has no
	# payload so this is a well-formed message of a server-to-client type
	# that has no case in client_receive()'s switch, so the server drops
	# the client via the default path.
	gpioctl-test-helper zero-msg "$SOCKPATH" 4
	run_prog grep -c "Unexpected message type 0 received from client" "$SOCKPATH.log"
	output_is "1"

	run_prog gpioctl -p "$SOCKPATH" ping
	status_is 0

	gpioctl_debug_teardown
}

test_gpioctl_server_disconnects_on_size_type_mismatch() {
	gpioctl_debug_setup

	# 553 bytes is the size of a reconfigure message but the all-zero type
	# field makes it MSG_TYPE_OK, which has no payload. The server must
	# reject the mismatch.
	gpioctl-test-helper zero-msg "$SOCKPATH" 553
	run_prog grep -c "Invalid message received from client" "$SOCKPATH.log"
	output_is "1"

	run_prog gpioctl -p "$SOCKPATH" ping
	status_is 0

	gpioctl_debug_teardown
}

test_gpioctl_server_validates_reconfigure_offsets() {
	gpiosim_chip sim0 num_lines=8

	local sim0=${GPIOSIM_CHIP_NAME[sim0]}

	gpioctl_debug_setup

	run_prog gpioctl -p "$SOCKPATH" -c "$sim0" request --output 1=inactive 2=inactive 3=inactive
	status_is 0

	# EINVAL (22) for anything but exactly the lines of the request, each once.
	run_prog gpioctl-test-helper reconfigure "$SOCKPATH" 0 1=1 2=1
	output_is "error 22"
	run_prog gpioctl-test-helper reconfigure "$SOCKPATH" 0 1=1 2=1 3=1 4=1
	output_is "error 22"
	run_prog gpioctl-test-helper reconfigure "$SOCKPATH" 0 1=1 2=1 4=1
	output_is "error 22"
	run_prog gpioctl-test-helper reconfigure "$SOCKPATH" 0 1=1 2=1 2=1
	output_is "error 22"
	run_prog gpioctl-test-helper reconfigure "$SOCKPATH" 99 1=1 2=1 3=1
	output_is "error 2"

	gpiosim_check_value sim0 1 0
	gpiosim_check_value sim0 2 0
	gpiosim_check_value sim0 3 0

	# The request order doesn't matter, the values follow their offsets.
	run_prog gpioctl-test-helper reconfigure "$SOCKPATH" 0 3=1 1=0 2=1
	output_is "ok"

	gpiosim_check_value sim0 1 0
	gpiosim_check_value sim0 2 1
	gpiosim_check_value sim0 3 1

	gpioctl_debug_teardown
}

# gpioctl talks to its server over an abstract Unix socket, which is shared
# by all processes of a network namespace and named after the user. Run in a
# namespace of our own, so that the tests don't use, and in the end stop, the
# server of the user running them. Carry on in the current one if we can't.
if [ -z "$GPIOTOOLS_TEST_NETNS" ] && command -v unshare > /dev/null &&
   unshare -n true 2> /dev/null; then
	export GPIOTOOLS_TEST_NETNS=1
	exec unshare -n "$BASH" "$0" "$@"
fi

# shellcheck source=tests/scripts/gpiod-bash-test-helper.inc
source gpiod-bash-test-helper.inc

# shellcheck source=/dev/null
source shunit2
