classdef TypeTest < matlab.unittest.TestCase
%TypeTest - Tests that the session and subject types add their Knowledge Graph properties
%
%   Run tests:
%       runtests('TypeTest')

    methods (Test)
        function testSessionHasSubjectStateProperties(testCase)
            testCase.verifyClassProperties("nansen.module.sharebrain.type.Session", ...
                ["SubjectAge", "SubjectAgeCategory", "SubjectWeight", ...
                 "SubjectAttributes", "SubjectStateKGId"], "nansen.metadata.type.Session")
        end

        function testSubjectHasKnowledgeGraphIdentifiers(testCase)
            testCase.verifyClassProperties("nansen.module.sharebrain.type.Subject", ...
                ["KGInstanceId", "KGLookupLabel"], "nansen.metadata.type.Subject")
        end
    end

    methods (Access = private)
        function verifyClassProperties(testCase, className, propertyNames, superclassName)
            metaClass = meta.class.fromName(className);
            testCase.assertNotEmpty(metaClass, className + " is not on the path.")
            testCase.verifyTrue(any(superclasses(char(className)) == string(superclassName)))

            propertyList = metaClass.PropertyList;
            for name = propertyNames
                property = propertyList(string({propertyList.Name}) == name);
                testCase.assertNumElements(property, 1, name)
                testCase.verifyTrue(property.SetObservable, name + " is not SetObservable")
                testCase.verifyEqual(property.DefiningClass.Name, char(className), name)
            end
        end
    end
end
