Utils.namespace("Skilltron.ui.file");

Skilltron.ui.file.LocalFileSelector = (function () {

    var LocalFileSelectorClass = function (config) {
        config = config || {};
        this.rootDocument = config.document || window.document; // Needed to be passed if this component is needed inside iframes
        this.id = config.id || "_harnessLocalFilePicker";
        this.allowedFileTypes = config.allowedFileTypes || []; // Array of supported Mime Types per the SupportedFileTypes ENUM (below)
        this.allowMultiSelect = config.allowMultiSelect || false;
        this.notallowedFileTypes = ["exe", "bat", "dmg", "cmd", "dll", "com", "executable", "sh"]; // "executable" here covers most of windows executable files
        this.onFileSelectChange = config.onFileSelectChange || Utils.emptyFn;
        this.onFileSelectionFailed = config.onFileSelectionFailed || Utils.emptyFn;
        this.isForExcelNameValidation = config.isForExcelNameValidation || false;

        var privateVars = {filePickerEl: null};

        this.getPrivateVars = function () {
            return privateVars;
        };

        this.init();
    };

    Utils.extend(LocalFileSelectorClass.prototype, {
        init: function () {
            this.remove();

            var filePickerEl = document.createElement('input');
            filePickerEl.id = this.id;
            filePickerEl.setAttribute("type", "file");
            if (this.allowMultiSelect) {
                filePickerEl.setAttribute("multiple", "multiple");
            }
            if (this.allowedFileTypes.length > 0) {
                filePickerEl.setAttribute("accept", this.allowedFileTypes.join(','));
            }
            // Make the file picker invisible
            filePickerEl.style.cssText += 'width: 0px; height: 0px; position: absolute; top: -100px; opacity: 0;';
            this.rootDocument.body.appendChild(filePickerEl);
            this.getPrivateVars().filePickerEl = filePickerEl;

            var me = this;
            filePickerEl.addEventListener("change", function () {
                var filePickValue = me.getPrivateVars().filePickerEl.files[0],
                    fileType = filePickValue.name.split(".").pop().toLowerCase();
                //check for Not allowed file types before checking allowed
                if (me.notallowedFileTypes.contains(fileType)) {
                    me.getPrivateVars().filePickerEl.value = "";
                    me.onFileSelectionFailed(fileType);
                    return;
                }
                let pattern = /^[a-zA-Z0-9\s\-_.]+$/;
                if(me.isForExcelNameValidation){
                  //Regex that supports file name of all languages - teams view
                   pattern = /^[\p{L}\p{N}\p{M}\s\-_.,]+$/u;
                }
                
                var fileName = filePickValue.name
                if(fileName.split('.').length>2 || !pattern.test(fileName)){
                    me.getPrivateVars().filePickerEl.value = "";
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("fileProcessor.suspiciousFileDetected").format(fileName) 
                    });
                    return
                }
                if (me.allowedFileTypes.length > 0 && !me.allowedFileTypes.contains(fileType)) {
                    me.getPrivateVars().filePickerEl.value = "";
                    me.onFileSelectionFailed(fileType);
                    return;
                }

                var inputContext = this;

                var reader = new FileReader();
                reader.onload = function (evt) {
                    if (evt.target.readyState === FileReader.DONE) {
                        var uint = new Uint8Array(evt.target.result)
                        var bytes = []
                        uint.forEach(function (byte) {
                            if (byte.toString().length == 1) {
                                byte = "0" + byte;
                            }
                            bytes.push(byte.toString(16))
                        });
                        var hex = bytes.join('').toUpperCase(),
                            possibleFileType = getMimetype(hex);
                        if (possibleFileType !== 0) {
                            me.onFileSelectionFailed(possibleFileType.extension);
                        } else {
                            me.onFileSelectChange(inputContext);
                        }
                    }
                }

                var getMimetype = function (signature) {
                    switch (true) {
                        case signature.startsWith('23212F62'):
                            return {'extension': 'sh', 'mimeType': 'text/x-sh'}
                        case signature.startsWith('4D5A'):
                            // this will take care of all executable files including COM, DLL, DRV, EXE, PIF, QTS, QTX, SYS ,VBX , VXD, FON, CPL
                            return {'extension': 'executable', 'mimeType': 'application/x-msdownload'}
                        case signature.startsWith('FA33'):
                            return {'extension': 'com', 'mimeType': 'application/x-msdownload'}
                        case signature.startsWith('40494620'):
                            return {'extension': 'cmd', 'mimeType': 'text/x-cmd'}
                        case signature.startsWith('40656368'):
                            return {'extension': 'bat', 'mimeType': 'magnus-internal/cgi'}
                        default:
                            return 0;
                    }
                }

                var slice = filePickValue.slice(0, 4); // slicing 1st 4 bits of file
                reader.readAsArrayBuffer(slice); // reading file as Array Buffer

            });
        },


        // Remove any instance of filepicker with the same id
        remove: function () {
            var currentFilePickerEl = document.getElementById(this.id);
            if (currentFilePickerEl && currentFilePickerEl.parentNode) {
                currentFilePickerEl.parentNode.removeChild(currentFilePickerEl);
            }
        },

        openFileBrowser: function () {
            this.getPrivateVars().filePickerEl.value = "";
            var evObj = document.createEvent('MouseEvents');
            evObj.initEvent('click', true, true);
            this.getPrivateVars().filePickerEl.dispatchEvent(evObj);
        },

        isFileSelected: function () {
            return !(typeof this.getPrivateVars().filePickerEl === "undefined" ||
                this.getPrivateVars().filePickerEl === null ||
                this.getPrivateVars().filePickerEl.value === null ||
                this.getPrivateVars().filePickerEl.value === "");
        },

        getFile: function () {
            return this.getPrivateVars().filePickerEl.files[0];
        },

        getFileSize: function () {
            return this.getPrivateVars().filePickerEl.files[0].size;
        },

        getFiles: function () {
            return this.getPrivateVars().filePickerEl.files;
        },

        getFileName: function () {
            var fileName = "";
            if (this.isFileSelected()) {
                fileName = this.getPrivateVars().filePickerEl.value.split('/').pop().split('\\').pop();
            }
            return fileName;
        },

        setAllowedFileTypes: function (allowedFileTypes) {
            this.allowedFileTypes = allowedFileTypes;
            this.getPrivateVars().filePickerEl.setAttribute("accept", this.allowedFileTypes.join(','));
        }
    });

    return LocalFileSelectorClass;
})();

module.exports = Skilltron.ui.file.LocalFileSelector;
