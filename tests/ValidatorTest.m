classdef ValidatorTest < matlab.unittest.TestCase
%ValidatorTest - Tests for the module's input validators and text helpers
%
%   Run tests:
%       runtests('ValidatorTest')

    properties (Constant)
        Uuid = "0b4a1f5e-0000-4000-8000-00000000abcd"
    end

    methods (Test)
        function testValidUuidPasses(testCase)
            testCase.verifyWarningFree( ...
                @() nansen.module.sharebrain.internal.validator.mustBeValidUUID(testCase.Uuid))
        end

        function testUppercaseUuidPasses(testCase)
            testCase.verifyWarningFree( ...
                @() nansen.module.sharebrain.internal.validator.mustBeValidUUID(upper(testCase.Uuid)))
        end

        function testMalformedUuidIsRefused(testCase)
            badValues = [ ...
                "0b4a1f5e00004000800000000000abcd", ...     % No hyphens
                "0b4a1f5e-0000-4000-8000-00000000abc", ...  % Too short
                "0b4a1f5e-0000-4000-8000-00000000abcdx", ... % Too long
                "zb4a1f5e-0000-4000-8000-00000000abcd", ... % Not hex
                ""];
            for value = badValues
                testCase.verifyError( ...
                    @() nansen.module.sharebrain.internal.validator.mustBeValidUUID(value), ...
                    "SHAREBRAIN:validator:InvalidUUID", "Value: " + value)
            end
        end

        function testCollabNameWithPrefixAndUuidPasses(testCase)
            testCase.verifyWarningFree( ...
                @() nansen.module.sharebrain.internal.validator.mustBeDataSharingCollabName( ...
                    "d-" + testCase.Uuid))
        end

        function testCollabNameWithoutPrefixIsRefused(testCase)
            testCase.verifyError( ...
                @() nansen.module.sharebrain.internal.validator.mustBeDataSharingCollabName(testCase.Uuid), ...
                ?MException)
        end

        function testCollabNameWithBadUuidIsRefused(testCase)
            testCase.verifyError( ...
                @() nansen.module.sharebrain.internal.validator.mustBeDataSharingCollabName("d-my-collab"), ...
                "SHAREBRAIN:validator:InvalidUUID")
        end

        function testToCamelCaseJoinsWords(testCase)
            testCase.verifyEqual(nansen.module.sharebrain.internal.toCamelCase("young adult"), "youngAdult")
        end

        function testToCamelCaseKeepsFirstLetterCase(testCase)
            testCase.verifyEqual(nansen.module.sharebrain.internal.toCamelCase("Mus musculus"), "MusMusculus")
        end

        function testToCamelCaseAcceptsCharAndCell(testCase)
            testCase.verifyEqual(nansen.module.sharebrain.internal.toCamelCase('male'), "male")
            testCase.verifyEqual(nansen.module.sharebrain.internal.toCamelCase({'rattus norvegicus'}), ...
                "rattusNorvegicus")
        end
    end
end
