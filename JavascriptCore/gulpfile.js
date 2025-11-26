var gulp = require('gulp'),
    concat = require('gulp-concat'),
	 streamCombiner = require('stream-combiner'),
    minifyjs = require('gulp-uglify');
	
	
function dest(paths) {
    return streamCombiner(paths.map(function (path) {
        return gulp.dest(path);
    }));
}

gulp.task('jsbuild', function (onComplete) {
    console.log('Starting jsbuild routine...');

    var jscoreConfig = require("./jscore-config.json");
    var jsSourceFiles = jscoreConfig["core-js-modules"];
    var BUILD_DESTINATION = ["../Skilltron/Scripts/Libraries/compiled","../SelfRegistrationWebApp/Scripts/Libraries/compiled"];

    var jsModuleNames = Object.keys(jsSourceFiles), jsModuleName, jsFiles, processed = 0;
    for (var i = 0, len = jsModuleNames.length; i < len; i++) {
        jsModuleName = jsModuleNames[i];
        jsFiles = jsSourceFiles[jsModuleName];
        console.log('Handling js module - ' + jsModuleName + ' - ' + jsFiles.length + ' js files..');

        (function (index, name, files) {
            var jsFilesList = [].concat(files);
            gulp.src(jsFilesList)
                .pipe(concat(name + '-all.js'))
                // .pipe(minifyjs({ output: { ascii_only: true } }))
                .pipe(dest(BUILD_DESTINATION))
                .on('end', function (err) {
                    console.log("Module " + (index + 1) + " - " + name + " - processed!");
                    processed++;
                    if (processed === len) {
                        console.log('ALL MODULES PROCESSED!!');
                        onComplete && onComplete();
                    }
                });
        })(i, jsModuleName, jsFiles);
    }
});

