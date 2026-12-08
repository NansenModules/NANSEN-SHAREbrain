function results = testToolbox(options)
%testToolbox - Run the module's tests and measure code coverage
%   RESULTS = testToolbox() runs every test in the tests folder and
%   measures the line coverage of the module's code in +nansen. It prints
%   the coverage of each file and writes a Cobertura report to
%   reports/codecoverage.xml in the root of the repository.
%
%   Files that start with a pattern listed in tests/.coverageignore, as a
%   path relative to the root of the repository, are left out of the
%   coverage, for example vendored code.
%
%   testToolbox(ReportFolder=FOLDER) writes the report to FOLDER instead.
%
%   NANSEN must be on the path. Run, from the root of the repository:
%       addpath("tools/tasks"); testToolbox()

    arguments
        options.ReportFolder (1,1) string = fullfile(rootFolder(), "reports")
    end

    import matlab.unittest.TestRunner
    import matlab.unittest.plugins.CodeCoveragePlugin
    import matlab.unittest.plugins.codecoverage.CoberturaFormat

    root = rootFolder();
    testsFolder = fullfile(root, "tests");
    addpath(root, testsFolder)

    if ~isfolder(options.ReportFolder)
        mkdir(options.ReportFolder)
    end
    reportFile = fullfile(options.ReportFolder, "codecoverage.xml");

    sourceFiles = coverageFileList(root);
    suite = matlab.unittest.TestSuite.fromFolder(testsFolder);
    runner = TestRunner.withTextOutput();
    runner.addPlugin(CodeCoveragePlugin.forFile(sourceFiles, ...
        Producing=CoberturaFormat(reportFile)))

    results = runner.run(suite);
    disp(table(results))
    printCoverageSummary(reportFile, root)
end

function folder = rootFolder()
    folder = string(fileparts(fileparts(fileparts(mfilename('fullpath')))));
end

function fileList = coverageFileList(root)
%coverageFileList The module's code files that the ignore file does not exclude
    listing = dir(fullfile(root, "+nansen", "**", "*.m"));
    fileList = fullfile(string({listing.folder}'), string({listing.name}'));
    relativePaths = replace(extractAfter(fileList, strlength(root) + 1), "\", "/");

    ignoreFile = fullfile(root, "tests", ".coverageignore");
    if isfile(ignoreFile)
        patterns = strtrim(string(splitlines(fileread(ignoreFile))));
        patterns(patterns == "" | startsWith(patterns, "#")) = [];
        if ~isempty(patterns)
            fileList = fileList(~startsWith(relativePaths, patterns));
        end
    end
end

function printCoverageSummary(reportFile, root)
%printCoverageSummary Lines covered per file and in total, from the Cobertura report
    xmlText = string(fileread(reportFile));
    classBlocks = extractBetween(xmlText, "<class ", "</class>");
    names = strings(numel(classBlocks), 1);
    covered = zeros(numel(classBlocks), 1);
    total = zeros(numel(classBlocks), 1);
    for i = 1:numel(classBlocks)
        block = char(classBlocks(i));
        names(i) = string(regexp(block, 'filename="([^"]*)"', 'tokens', 'once'));
        % The lines of the class follow its methods, which list them again
        methodsEnd = strfind(block, '</methods>');
        if ~isempty(methodsEnd)
            block = block(methodsEnd(end):end);
        end
        tokens = regexp(block, '<line [^>]*hits="(\d+)"', 'tokens');
        hits = zeros(1, 0);
        if ~isempty(tokens)
            hits = str2double([tokens{:}]);
        end
        total(i) = numel(hits);
        covered(i) = nnz(hits > 0);
    end
    names = erase(replace(names, "\", "/"), replace(root, "\", "/") + "/");
    summary = table(names, total, covered, round(100 * covered ./ max(total, 1)), ...
        VariableNames=["File", "Lines", "Covered", "Percent"]);
    disp(sortrows(summary, "File"))
    fprintf("Line coverage: %d of %d lines (%.1f%%)\n", sum(covered), sum(total), ...
        100 * sum(covered) / max(sum(total), 1))
end
