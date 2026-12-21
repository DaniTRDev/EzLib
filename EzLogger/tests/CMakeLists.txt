
EzCMK_AddTest(TESTED_TARGET "EzLogger"
        TEST_NAME "ConsoleTest"
        TEST_FILES "ConsoleTest.cpp"
)

EzCMK_AddTest(TESTED_TARGET "EzLogger"
        TEST_NAME "FileTest"
        TEST_FILES "FileTest.cpp"
)

EzCMK_AddTest(TESTED_TARGET "EzLogger"
        TEST_NAME "ConcurrencyTest"
        TEST_FILES "ConcurrencyTest.cpp"
)