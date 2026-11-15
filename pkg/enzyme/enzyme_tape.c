/*
 * Byte stack for the custom derivative rules of pkg/enzyme: the augmented
 * forward pass of a rule pushes what its reverse pass needs, the reverse
 * pass (run in the reverse order of the forward calls) pops it.
 *
 *   CALL ENZ_TAPE_PUSH_BYTES( var, nBytes )
 *   CALL ENZ_TAPE_POP_BYTES ( var, nBytes )
 */

#include "FC_NAMEMANGLE.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static char *enz_tape = NULL;
static size_t enz_tape_size = 0, enz_tape_cap = 0;

void FC_NAMEMANGLE(enz_tape_push_bytes)(const void *var, const int *nBytes) {
  size_t n = (size_t)*nBytes;
  if (enz_tape_size + n > enz_tape_cap) {
    size_t cap = enz_tape_cap ? 2 * enz_tape_cap : (size_t)1 << 20;
    while (cap < enz_tape_size + n)
      cap *= 2;
    char *t = realloc(enz_tape, cap);
    if (!t) {
      fprintf(stderr, "ENZ_TAPE_PUSH_BYTES: out of memory (%zu bytes)\n",
              cap);
      abort();
    }
    enz_tape = t;
    enz_tape_cap = cap;
  }
  memcpy(enz_tape + enz_tape_size, var, n);
  enz_tape_size += n;
}

void FC_NAMEMANGLE(enz_tape_pop_bytes)(void *var, const int *nBytes) {
  size_t n = (size_t)*nBytes;
  if (n > enz_tape_size) {
    fprintf(stderr, "ENZ_TAPE_POP_BYTES: tape underflow (%zu > %zu)\n", n,
            enz_tape_size);
    abort();
  }
  enz_tape_size -= n;
  memcpy(var, enz_tape + enz_tape_size, n);
}

/* ENZ_TAPE_BYTES_USED( n ): bytes on the tape (0 after a complete reverse) */
void FC_NAMEMANGLE(enz_tape_bytes_used)(long long *n) { *n = (long long)enz_tape_size; }
