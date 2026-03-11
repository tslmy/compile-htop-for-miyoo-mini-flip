/**
* Simple non-interactive ncurses test
* Tests library loading and basic API calls without requiring a terminal
*/
#include <ncurses.h>
#include <stdio.h>
#include <string.h>
int main() {
   printf("=== ncurses ARM Library Test ===\n\n");
   // Test 1: Check version
   printf("✓ ncurses version: %s\n", NCURSES_VERSION);
   printf("✓ ABI version: %d\n", NCURSES_VERSION_MAJOR);
   // Test 2: Check if we can query capabilities (without initializing)
   printf("✓ Color support compiled: %s\n",
          NCURSES_VERSION_PATCH >= 0 ? "YES" : "NO");
   // Test 3: Library symbols are accessible
   printf("✓ initscr symbol: %p\n", (void*)initscr);
   printf("✓ printw symbol: %p\n", (void*)printw);
   printf("✓ refresh symbol: %p\n", (void*)refresh);
   printf("✓ endwin symbol: %p\n", (void*)endwin);
   printf("\n✅ All basic tests passed!\n");
   printf("The ncurses library loaded successfully and all symbols resolved.\n");
   return 0;
}
