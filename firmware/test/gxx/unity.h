// Mini-remplaçant de Unity pour compiler les tests avec g++ seul
// (sans PlatformIO). Ne couvre que les macros utilisées par test/test_core.
#pragma once
#include <math.h>
#include <stdio.h>
#include <string.h>

extern int unity_echecs, unity_tests;
extern const char* unity_test_courant;
#define UNITY_ECHEC(msg)                                                              \
  do {                                                                                \
    printf("  ECHEC %s (%s:%d) : %s\n", unity_test_courant, __FILE__, __LINE__, msg); \
    unity_echecs++;                                                                   \
    return;                                                                           \
  } while (0)
#define TEST_ASSERT_TRUE(c) do { if (!(c)) UNITY_ECHEC(#c); } while (0)
#define TEST_ASSERT_FALSE(c) TEST_ASSERT_TRUE(!(c))
#define TEST_ASSERT_TRUE_MESSAGE(c, m) do { if (!(c)) UNITY_ECHEC(m); } while (0)
#define TEST_ASSERT_EQUAL(a, b) do { if ((long long)(a) != (long long)(b)) { char _m[160]; snprintf(_m, sizeof _m, "%s == %s : attendu %lld, obtenu %lld", #a, #b, (long long)(a), (long long)(b)); UNITY_ECHEC(_m); } } while (0)
#define TEST_ASSERT_EQUAL_INT(a, b) TEST_ASSERT_EQUAL(a, b)
#define TEST_ASSERT_EQUAL_UINT16(a, b) TEST_ASSERT_EQUAL(a, b)
#define TEST_ASSERT_EQUAL_UINT32(a, b) TEST_ASSERT_EQUAL(a, b)
#define TEST_ASSERT_NOT_NULL(p) TEST_ASSERT_TRUE((p) != nullptr)
#define TEST_ASSERT_NULL(p) TEST_ASSERT_TRUE((p) == nullptr)
#define TEST_ASSERT_EQUAL_STRING(a, b) do { if (strcmp((a), (b))) { char _m[200]; snprintf(_m, sizeof _m, "attendu \"%s\", obtenu \"%s\"", (a), (b)); UNITY_ECHEC(_m); } } while (0)
#define TEST_ASSERT_FLOAT_WITHIN(d, a, b) do { if (fabs((double)(a) - (double)(b)) > (d)) { char _m[160]; snprintf(_m, sizeof _m, "%s : attendu %g, obtenu %g", #b, (double)(a), (double)(b)); UNITY_ECHEC(_m); } } while (0)
#define UNITY_BEGIN() (unity_echecs = 0, unity_tests = 0)
#define RUN_TEST(f) do { unity_test_courant = #f; unity_tests++; int _avant = unity_echecs; f(); printf("%s %s\n", unity_echecs == _avant ? "  ok   " : "  ÉCHEC", #f); } while (0)
#define UNITY_END() (printf("%d tests, %d échec(s)\n", unity_tests, unity_echecs), unity_echecs)
