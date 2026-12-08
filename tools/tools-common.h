/* SPDX-License-Identifier: GPL-2.0-or-later */
/* SPDX-FileCopyrightText: 2017-2021 Bartosz Golaszewski <bartekgola@gmail.com> */
/* SPDX-FileCopyrightText: 2022 Kent Gibson <warthog618@gmail.com> */

#ifndef __GPIOD_TOOLS_COMMON_H__
#define __GPIOD_TOOLS_COMMON_H__

#include <gpiod.h>

#include "gpiotools.h"

/*
 * Various helpers for the GPIO tools.
 *
 * NOTE: This is not a stable interface - it's only to avoid duplicating
 * common code.
 */

#define NORETURN		__attribute__((noreturn))
#define PRINTF(fmt, arg)	__attribute__((format(printf, fmt, arg)))

#define GETOPT_NULL_LONGOPT	NULL, 0, NULL, 0

#define MAX_LINES_PER_REQUEST	64

#define resolved_line		gpiotools_resolved_line
#define resolved_chip		gpiotools_resolved_chip
#define line_resolver		gpiotools_line_resolver

void set_prog_name(const char *name);
const char *get_prog_name(void);
const char *get_prog_short_name(void);
void print_error(const char *fmt, ...) PRINTF(1, 2);
void print_perror(const char *fmt, ...) PRINTF(1, 2);
void die(const char *fmt, ...) NORETURN PRINTF(1, 2);
void die_oom(void) NORETURN;
void die_perror(const char *fmt, ...) NORETURN PRINTF(1, 2);
void flush_stdout_or_die(void);
void print_version(void);
int parse_bias_or_die(const char *option);
int parse_line_value_or_die(const char *option);
char *split_line_value(char *arg, char **value);
bool parse_line_values(int num_lines, char **lvs, char **lines,
		       enum gpiod_line_value *values, bool interactive);
void parse_line_values_or_die(int num_lines, char **lvs, char **lines,
			      enum gpiod_line_value *values);
long long parse_period(const char *option);
unsigned long long parse_period_or_die(const char *option);
void sleep_us(unsigned long long period);
int parse_uint(const char *option);
unsigned int parse_uint_or_die(const char *option);
void print_bias_help(void);
void print_chip_help(void);
void print_period_help(void);
void print_event_format_help(void);
void print_event_time(uint64_t evtime, int format);

struct event_info {
	uint64_t timestamp_ns;
	unsigned int offset;
	int event_type;
	const char *line_name;
	const char *chip_name;
};

struct event_format_opts {
	int timestamp_fmt;
	const char *fmt;
	bool show_chip;
	bool unquoted;
};

void print_event(const struct event_info *ev,
		 const struct event_format_opts *opts);

void print_line_attributes(struct gpiod_line_info *info, bool unquoted_strings);
void print_line_id(struct line_resolver *resolver, int chip_num,
		   unsigned int offset, const char *chip_id, bool unquoted);
void print_line_vals(struct line_resolver *resolver, bool is_unquoted,
		     bool is_numeric);
bool chip_path_lookup(const char *id, char **path_ptr);
int chip_paths(const char *id, char ***paths_ptr);
int all_chip_paths(char ***paths_ptr);
struct line_resolver *resolve_lines(int num_lines, char **lines,
				    const char *chip_id, bool strict,
				    bool by_name);
struct line_resolver *resolver_init(int num_lines, char **lines, int num_chips,
				    bool strict, bool by_name);
bool resolve_lines_by_offset(struct line_resolver *resolver,
			     unsigned int num_lines);
bool resolve_done(struct line_resolver *resolver);
void validate_resolution(struct line_resolver *resolver, const char *chip_id);
void validate_num_lines_per_chip(struct line_resolver *resolver);
void free_line_resolver(struct line_resolver *resolver);
int get_line_offsets_and_values(struct line_resolver *resolver, int chip_num,
				unsigned int *offsets,
				enum gpiod_line_value *values);
const char *get_chip_name(struct line_resolver *resolver, int chip_num);
const char *get_line_name(struct line_resolver *resolver, int chip_num,
			  unsigned int offset);
void set_line_values(struct line_resolver *resolver, int chip_num,
		     enum gpiod_line_value *values);

#endif /* __GPIOD_TOOLS_COMMON_H__ */
