Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.FlashcardPageItemViewV2 = React.createClass({
    propTypes: {
        flashcardPageItem: React.PropTypes.object,
        onSelection: React.PropTypes.func,
        isActive: React.PropTypes.bool,
        isLearner: React.PropTypes.bool,
        onDeletion: React.PropTypes.func,
        activityId: React.PropTypes.number,
        audioPlayer: React.PropTypes.object,
        onLoadComplete: React.PropTypes.func,
        editImage: React.PropTypes.func,
        isPageActive: React.PropTypes.bool,
        onItemUpdate: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            isActive: false,
            isLearner: true,
            onDeletion: Utils.emptyFn,
            audioPlayer: null,
            onLoadComplete: Utils.emptyFn,
            editImage: function(a, cb) { cb(); },
            imageEditInProgress: false,
            isPageActive: false,
            onItemUpdate: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            deleteConfirmationVisible: false,
            isFileNotSupported: false
        };
    },

    componentDidUpdate: function(){
        //this.props.onItemUpdate();
    },

    componentDidMount: function () {
        var me = this;
        if (this.props.flashcardPageItem.itemType === Skilltron.model.flashcard.FlashcardPageItem.TYPE.TEXT) {
            //check and convert draftjs JSON to froala JSON
            this.checkAndConvertTextItemContent();
            this.notifyLoadComplete();
        } else if (this.props.flashcardPageItem.itemType === Skilltron.model.flashcard.FlashcardPageItem.TYPE.IMAGE) {
            var imageUrl = this.props.flashcardPageItem.getImageUrl();
            var fileSelector;
            if (this.props.canEdit) {
                fileSelector = new Skilltron.ui.file.LocalFileSelector(
                    {
                        allowedFileTypes: ["jpeg", "jpg", "png", "gif"],
                        onFileSelectChange: this.onImageSelected,
                        onFileSelectionFailed: this.onFileFailed
                    }
                );
                this.setState({fileSelector: fileSelector});
            }
            if (imageUrl === "" && fileSelector && this.props.autoTriggerFileSelector) {
                fileSelector.openFileBrowser();
            }
            if(this.props.isLearner){
                if(imageUrl != null){
                    var img = document.createElement('img');
                    img.onload = function(){ me.notifyLoadComplete(); }
                    img.onerror = function(){ me.notifyLoadComplete(); }
                    img.src = imageUrl;
                }else{
                    me.notifyLoadComplete();
                }
            }
        } else if (this.props.flashcardPageItem.itemType === Skilltron.model.flashcard.FlashcardPageItem.TYPE.VIDEO) {
            var videoUrl = this.props.flashcardPageItem.getVideoUrl();
            var fileSelector;
            if (this.props.canEdit) {
                fileSelector = new Skilltron.ui.file.LocalFileSelector(
                    {
                        allowedFileTypes: ["mp4"],
                        onFileSelectChange: this.onVideoSelected,
                        onFileSelectionFailed: this.onFileFailed
                    }
                );
                this.setState({fileSelector: fileSelector});
            }
            if (videoUrl === "" && fileSelector && this.props.autoTriggerFileSelector) {
                fileSelector.openFileBrowser();
            }
            if (videoUrl !== "") {
                this.initializeFlowplayer(videoUrl);
            }else{
                this.notifyLoadComplete();
            }
        } else if (this.props.flashcardPageItem.itemType === Skilltron.model.flashcard.FlashcardPageItem.TYPE.AUDIO) {
            var audioUrl = this.props.flashcardPageItem.getAudioUrl();
            if (audioUrl !== "" && !!this.props.audioPlayer) {
                this.bindAudioEvents(this.props.audioPlayer);
            }
        }
    },

    notifyLoadComplete: function(){
        if(this.props.isLearner){
            this.props.onLoadComplete(this.props.flashcardPageItem);
        }
    },

    isLoaded: function(){
        return this.state.isLoaded;
    },

    bindAudioEvents: function (audioPlayer) {
        if (!audioPlayer) {
            return;
        }
        audioPlayer.on("play", this.onAudioPlayerPlay);
        audioPlayer.on("pause", this.onAudioPlayerPause);
        audioPlayer.on("stop", this.onAudioPlayerStop);
        audioPlayer.on("end", this.onAudioPlayerStop);
    },

    unbindAudioEvents: function (audioPlayer) {
        if (!audioPlayer) {
            return;
        }
        audioPlayer.off("play", this.onAudioPlayerPlay);
        audioPlayer.off("pause", this.onAudioPlayerPause);
        audioPlayer.off("stop", this.onAudioPlayerStop);
        audioPlayer.off("end", this.onAudioPlayerStop);
    },

    onAudioPlayerPlay: function () {
        var me = this;
        clearInterval(me.state.repeatHandler);
        var repeatHandler = setInterval(function () {
            me.setState({
                audioPlayingDuration: me.props.audioPlayer.seek()
            });
        }, 300);
        me.setState({
            repeatHandler: repeatHandler
        });
    },
    onAudioPlayerPause: function () {
        var me = this;
        clearInterval(me.state.repeatHandler);
    },
    onAudioPlayerEnd: function () {
        var me = this;
        clearInterval(me.state.repeatHandler);
    },
    onAudioPlayerStop: function () {
        var me = this;
        clearInterval(me.state.repeatHandler);
        me.setState({
            audioPlayingDuration: me.props.audioPlayer.duration()
        });
    },
    initializeFlowplayer: function (videoUrl) {
        var videoType = videoUrl.split('?')[0].split(".").pop().toLowerCase();
        var me = this;
        if (videoType == "m3u8") {
            videoType = "application/x-mpegurl";
        } else {
            videoType = "video/{0}".format(videoType);
        }

        var sources = [];
        sources.push({type: videoType, src: videoUrl});

        if (this.state.flowplayerInstance) {
            this.state.flowplayerInstance.load(sources);
        } else {
            var fpKeyValue = Skilltron.app.AppHelper.getFlowPlayerKey();
            var playerId = "#flowplayerEl-{0}".format(this.props.flashcardPageItem.pageItemId);
            var flowplayerInstance = flowplayer(playerId, {
                clip: {
                    hlsjs: {
                        safari: true
                    },
                    sources: sources
                },
                key: fpKeyValue,
                embed: false,
                share: false,
                keyboard: false
            });
            if(this.props.isLearner){
                flowplayerInstance?.one('load ready error', function(){
                    me.notifyLoadComplete();
                });
            }
            flowplayerInstance?.bind("resume", this.props?.onResumeVideo);
            this.setState({flowplayerInstance: flowplayerInstance});
        }
    },

    isVertical: function () {
        return this.props.flashcardPageItem.isVertical();
    },

    componentWillUpdate: function (nextProps, nextState) {
        if (this.props.isActive && !nextProps.isActive  ) {
            // save value to model Class
            if(this.props.flashcardPageItem.itemType === Skilltron.model.flashcard.FlashcardPageItem.TYPE.TEXT) {
                var editorContent = this.refs["pageItemEditor"].$editor.html();
                this.props.flashcardPageItem.setItemContent(Utils.extend(this.props.flashcardPageItem.getItemContent() || {}, {
                    htmlContent: editorContent
                }));
            }
            this.props.onItemUpdate();
        }
    },

    componentWillReceiveProps: function (nextProps) {
        if (this.props.flashcardPageItem.itemType === Skilltron.model.flashcard.FlashcardPageItem.TYPE.AUDIO
            && this.props.audioPlayer != nextProps.audioPlayer
            && !!nextProps.audioPlayer) {
            this.bindAudioEvents(nextProps.audioPlayer);
        }
        var flowplayerInstance = this.state.flowplayerInstance;
        if (!nextProps.isPageActive &&
            flowplayerInstance &&
            flowplayerInstance.playing
        ) {
            flowplayerInstance.pause();
        }
        if(nextProps?.isPauseFlowPlayer  && flowplayerInstance && flowplayerInstance.playing){
            flowplayerInstance.pause();
        }
    },

    componentWillUnmount: function () {
        clearInterval(this.state.repeatHandler);
        this.state.flowplayerInstance?.unbind("resume", this.props?.onResumeVideo);
        this.unbindAudioEvents(this.props.audioPlayer);
    },

    insertImage: function () {
        this.state.fileSelector.openFileBrowser();
    },

    removeImage: function () {
        this.props.flashcardPageItem.setImageUrl({
            url: '',
            consumableUrl: ''
        });
    },

    editImage: function(){
        var me = this;
        var imagePath = this.props.flashcardPageItem.getPrimaryImageRelativeUrl();
        this.setState({
            imageEditInProgress: true
        });
        new Heuristix.AjaxCaller({
            callType: "GET",
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("/api/flashcards/getSharedAccessUrl?imagePath={0}".format(imagePath)),
            callback: function(consumableUrl){
                me.props.flashcardPageItem.setPrimaryImageUrl({
                    url: imagePath,
                    consumableUrl: JSON.parse(consumableUrl)
                })
                me.cropImage(me.props.flashcardPageItem.getPrimaryImageUrl());
                me.setState({
                    imageEditInProgress: false
                });
            }
        }).submitRequest()
    },

    removeVideo: function () {
        if (!!this.state.flowplayerInstance) {
            this.state.flowplayerInstance.shutdown();
            this.setState({
                flowplayerInstance: null
            })
        }
        this.props.flashcardPageItem.setVideoUrl({
            url: '',
            consumableUrl: ''
        });
    },

    toggleAudioPlay: function () {
        if (!!this.props.audioPlayer) {
            this.props.audioPlayer.playing() ? this.props.audioPlayer.pause() : this.props.audioPlayer.play();
        }
    },
    toggleAudioMute: function () {
        if (!!this.props.audioPlayer) {
            this.props.audioPlayer.mute(!this.props.audioPlayer.mute());
            this.setState({});
        }
    },

    pauseVidePlay () {
        if (!!this.state.flowplayerInstance) {
            this.state.flowplayerInstance.playing && this.state.flowplayerInstance.pause()
        }
    },

    render: function () {

        if (this.props.flashcardPageItem.itemType === Skilltron.model.flashcard.FlashcardPageItem.TYPE.AUDIO) {
            //don't render audio if the player is not available
            if (!this.props.audioPlayer) {
                return (null);
            }
            //return the html to render
            var progress = (this.state.audioPlayingDuration || 0) / ((this.props.flashcardPageItem.getItemContent() || {}).duration || 1);
            var radius = 20;
            var cirucmference = 2 * Math.PI * radius;
            var strokeWidth = 4;
            var offsetCircumference = (1 - progress) * cirucmference;

            var isPlaying = !!this.props.audioPlayer && this.props.audioPlayer.playing();
            var isMuted = !!this.props.audioPlayer && this.props.audioPlayer.mute();
            return (
                <div className="audio-playback-container">
                    <div className="audio-progress-container">
                        <svg width={2 * radius} height={2 * radius} viewBox="0 0 44 44">
                            <circle cx={radius + (strokeWidth / 2)} cy={radius + (strokeWidth / 2)} r={radius}
                                    fill="none"
                                    stroke="#00bf4f" strokeWidth={strokeWidth}
                                    strokeDasharray={cirucmference} strokeLinecap="round"
                                    strokeDashoffset={offsetCircumference}/>
                        </svg>
                        <AppButton buttonIconCls="icon-audio" uniqueId={1756101689268}/>
                    </div>
                    <div className="audio-controls">
                        <AppButton buttonIconCls={isPlaying ? "icon-pause_s" : "icon-play_s"}
                                   buttonCls="button-audio-playpause"
                                   clickHandler={this.toggleAudioPlay} uniqueId={1756101720366}/>
                        <AppButton buttonIconCls="icon-audio"
                                   buttonCls={isMuted ? "button-audio-volume mute" : "button-audio-volume"}
                                   clickHandler={this.toggleAudioMute} uniqueId={1756101738349}/>
                    </div>
                </div>
            );
        }

        var flashItemCls = "flashcard-page-item {0} {1}".format(
            this.props.canEdit ? 'edit' : '',
            this.isVertical() ? 'fullscreen' : ''
            ),
            toRender = "",
            customStyle = {};
        if (this.props.flashcardPageItem.itemType === Skilltron.model.flashcard.FlashcardPageItem.TYPE.TEXT) {
            toRender = this.getEditor(this.props.isTemplate, this.props.theme, this.props.themeColor);
            customStyle = {
                background: this.getTextItemBackground()
            };
        } else if (this.props.flashcardPageItem.itemType === Skilltron.model.flashcard.FlashcardPageItem.TYPE.IMAGE) {
            flashItemCls += " image-item ";
            var imageUrl = this.props.flashcardPageItem.getImageUrl();
            if (imageUrl === "") {
                flashItemCls += " source-not-selected ";
                // render placeholder
                if (this.state.fileSelector) {
                    toRender = (
                        <AppButton buttonIconCls="icon-image-item"
                                   buttonLabel={S.getLocaleText("flashCardView.addImageButtonLabelTwo")}
                                   buttonCls="add-image-button"
                                   clickHandler={this.insertImage}
                                //    buttonLabelColor={this.props.themeColor}
                                   buttonIconColor={this.props.themeColor} uniqueId={1756101760339}/>
                    );
                }
            } else {
                toRender = [
                    this.isVertical()
                        ? <div className="cover-image" style={{backgroundImage: 'url("{0}")'.format(imageUrl)}}></div>
                        : <SkilltronUI.util.SlickImage ctrCls="preview-image" imageUrl={imageUrl}/>
                ];
                if (this.props.canEdit) {
                    toRender.push(
                        this.getReuploadControls(
                            this.insertImage,
                            this.removeImage,
                            this.state.imageEditInProgress ? null : this.editImage
                        )
                    );
                }
            }
        } else {
            flashItemCls += " video-item ";
            var videoUrl = this.props.flashcardPageItem.getVideoUrl();
            if (videoUrl === "") {
                // render placeholder
                flashItemCls += " source-not-selected ";
                if (this.state.fileSelector) {
                    toRender = (
                        <AppButton buttonIconCls="icon-video"
                                   buttonLabel={S.getLocaleText("flashCardView.addVideoButtonLabelTwo")}
                                   buttonCls="add-image-button"
                                   clickHandler={this.insertImage}
                                //    buttonLabelColor={this.props.themeColor}
                                   buttonIconColor={this.props.themeColor} uniqueId={1756101788493} />
                    );
                }
            } else {
                // render video
                var itemContent = this.props.flashcardPageItem.getItemContent() || {};
                var style = !itemContent.thumbnailConsumableUrl ? {} : {
                    backgroundImage: "url('{0}')".format(itemContent.thumbnailConsumableUrl)
                };
                var playerId = "flowplayerEl-{0}".format(this.props.flashcardPageItem.pageItemId);
                toRender = [
                    <div className={"flowplayer fixed-controls no-toggle video-activity-element "}
                         id={playerId}
                         style={style}
                         ref="flowplayerRef"/>
                ];
                if (this.props.canEdit) {
                    toRender.push(this.getReuploadControls(this.insertImage, this.removeVideo));
                }
            }
        }
        var deleteButton = "";
        if (this.props.canEdit && !this.props.isTemplate) {
            flashItemCls += " active";
            deleteButton = <AppButton buttonCls="icon-delete secondary-button" clickHandler={this.removeThisItem} uniqueId={1756101809743} />
        }
        if(this.state.deleteConfirmationVisible){
            flashItemCls += " delete-confirmation-visible";
        }

        return (
            <div className={flashItemCls} onClick={this.updateActiveItem} style={customStyle}>
                {toRender}
                {deleteButton}
                {this.displayDeleteConfirmation()}
                {this.displayFileNotSupportedMessage()}
            </div>
        );
    },

    getReuploadControls: function (uploadHandler, removeHandler, editHandler) {
        var buttons = [];
        if(!!editHandler){
            buttons.push(
                <AppButton buttonCls="button-edit item-edit"
                    buttonIconCls="icon-edit"
                    clickHandler={editHandler} uniqueId={1756101829864} />
            );
        }
        return (
            <div className="item-edit-controls">
                {
                    buttons.concat([
                        <AppButton buttonCls="button-reupload item-reupload"
                                   buttonIconCls="icon-reupload"
                                   clickHandler={uploadHandler} uniqueId={1756101848101}/>,
                        <AppButton buttonIconCls="icon-trash"
                                   buttonCls="button-trash item-trash"
                                   clickHandler={removeHandler} uniqueId={1756101863281}/>
                    ])
                }
            </div>
        );
    },

    getTextItemBackground: function(){
        var opacity = this.props.flashcardPageItem.getBackgroundOpacity() / 100;
        switch (this.props.flashcardPageItem.getBackgroundGradientDirection()) {
            case Skilltron.model.flashcard.FlashcardPageItem.GRADIENT_DIRECTION.TOP_TO_BOTTOM:
                return "linear-gradient(to bottom, rgba(0,0,0,{0}), rgba(0,0,0,0))".format(opacity);
            case Skilltron.model.flashcard.FlashcardPageItem.GRADIENT_DIRECTION.BOTTOM_TO_TOP:
                return "linear-gradient(to top, rgba(0,0,0,{0}), rgba(0,0,0,0))".format(opacity);
            case Skilltron.model.flashcard.FlashcardPageItem.GRADIENT_DIRECTION.NONE:
            default:
                return "rgba(0, 0, 0, {0})".format(opacity);
        }
    },

    editorConfig: function (isTemplate, theme, themeColor) {
        var me = this;
        var toolbarButtons = ['bold', 'italic', 'underline', 'color', 'align', 'fontSize', 'fontFamily', 'lineHeight'];
        if (!isTemplate) {
            toolbarButtons = toolbarButtons.concat(['formatOL', 'formatUL']);
        }
        var handleToolBarContainerClick = function(editor){
            return function(){
                me.toolBarClick = true;
                me.firstTimeFocus = false;
            }
        }
        return {
            toolbarContainer: '.toolbar-content-' + this.props.activePageIndex,
            fontSize: Array.apply(null, {length: 40}).map(function(n, i){return (8 + i).toString();}).concat(['42', '48', '60', '72', '96']),
            toolbarButtons: toolbarButtons,
            toolbarBottom: true,
            charCounterCount: false,
            keepFormatOnDelete: true,
            quickInsertTags: [],
            key: Skilltron.app.AppHelper.getFroalaEditorKey(location.hostname),
            placeholderText: this.props.canEdit ? S.getLocaleText("flashCardView.textPlaceHolder") : '',
            fontFamilySelection: true,
            fontFamily: {
                'Custom-Regular'              : 'Regular',
                'Custom-Medium'               : 'Medium',
                'Custom-SemiBold'             : 'Semibold',
                'Custom-Bold'                 : 'Bold',
                "Roboto,sans-serif"             : 'Roboto',
                "Oswald,sans-serif"             : 'Oswald',
                "Montserrat,sans-serif"         : 'Montserrat',
                "'Open Sans Condensed',sans-serif"        : 'Open Sans',
                "Lato,sans-seriff"              :"Lato",
                "Source Sans Pro,sans-seriff"   :"Source Sans Pro",
                "Raleway,sans-seriff"           :"Raleway"
            },
            events: {
                'froalaEditor.initialized': function (e, editor) {
                    if (!me.props.canEdit) {
                        editor.edit.off();
                    }
                    editor.toolbar.hide();
                    editor.$el.css('background-color', 'transparent');
                    var fontColor = (theme === 'colorTheme') ? themeColor : 'black';
                    if(me.props.previewLayout === "fixed") {
                        if (me.props.flashcardPageItem.getItemContent() && me.props.flashcardPageItem.getItemContent().type === "question") {
                            fontColor = (theme === 'colorTheme') ? me.props.themeBackgroundColor : 'black';
                        } else if(me.props.flashcardPageItem.getItemContent() && me.props.flashcardPageItem.getItemContent().type === "option") {
                            fontColor = "black";
                        } else {
                            fontColor = Skilltron.model.flashcard.FlashcardPage.getFontColor(me.props.themeBackgroundColor,me.props.themeColor)
                        }
/*                        if(me.props.isLearner && me.props.flashcardPageItem.getItemContent().type === "question") {
                            fontColor = (theme === 'colorTheme') ? me.props.themeBackgroundColor : 'black';
                        }*/
                    } else if(me.props.flashcardPageItem.getItemContent() && me.props.flashcardPageItem.getItemContent().type === "option") {
                        fontColor = "black";
                    }
                    editor.$el.css('color', fontColor);

                    me.isToolbarEventAdded = false;
                    // me.handleFroalaToolbarHide = handleFroalaToolbarHide(editor);
                    me.handleToolBarContainerClick = handleToolBarContainerClick(editor);

                    editor.events.on('drop', function (dropEvent) {
                        dropEvent.preventDefault();
                        return false;
                    }, true);
                },
                'froalaEditor.focus': function (e, editor) {
                    if (me.props.canEdit) {
                        if(!me.isToolbarEventAdded){
                            document.getElementsByClassName('flashcard-text-editor-' + me.props.activePageIndex)[0]
                            .addEventListener('mousedown', me.handleToolBarContainerClick);
                            me.isToolbarEventAdded = true;
                        }
                        document.getElementsByClassName('flashcard-text-editor-' + me.props.activePageIndex)[0].style.display = 'block';
                        editor.toolbar.show();
                        document.addEventListener('click', me.handleFroalaToolbarHide);
                        me.toolBarClick = false;
                        if(!me.editorFocused){
                            me.firstTimeFocus = true;
                        }
                    }
                    me.editorFocused = true;
                },
                'froalaEditor.click': function(e, editor){
                    me.firstTimeFocus = false;
                },
                'froalaEditor.blur': function (e, editor) {
                    if(me.toolBarClick){
                        //editor.events.focus(true);
                    }else{
                        document.getElementsByClassName('flashcard-text-editor-' + me.props.activePageIndex)[0].style.display = 'none';
                        editor.toolbar.hide();
                        me.toolBarClick = false;
                    }
                },
                'froalaEditor.keydown': function (e, editor, event) {
                    if (editor.$el.text() === '') {
                        if (event.keyCode === 8 || event.keyCode === 46) {
                            //To-Do Format is lost when backspace or delete pressed twice on the editor when there is no content
                        }
                    }
                },
                'froalaEditor.toolbar.hide': function (e, editor) {
                    me.editorFocused = false;
                },
                'froalaEditor.toolbar.show': function (e, editor) {
                    editor.$tb.children().click(function () {
                        //To-Do if nothing selected on the editor, need to format everything inside the editor
                    });
                }
            }
        }
    },

    getEditor: function (isTemplate, theme, themeColor) {
        return (
            <FroalaEditor
                key={this.props.flashcardPageItem.pageItemId}
                tag='textarea'
                config={this.editorConfig(isTemplate, theme, themeColor)}
                ref="pageItemEditor"
                model={(this.props.flashcardPageItem.getItemContent() || {}).htmlContent || ''}
                onModelChange={this.handleContentChange}/>
        )
    },

    /**
     * Converts draftjs data to froala content
     * and sets it to page item content
     */
    checkAndConvertTextItemContent: function () {
        //check if draftjs text
        var itemContent = this.props.flashcardPageItem.getItemContent() || {};
        var htmlContent = "";
        var getHtmlFromDraftjsContent = function (item) {
            try {
                if (typeof item === "object" && item !== null) {
                    return DraftConvert.convertToHTML(Draft.convertFromRaw(item));
                }
                return "";
            } catch (e) {
                return ""
            }
        }
        if (itemContent.htmlContent) {
            htmlContent = itemContent.htmlContent;
        } else {
            htmlContent = getHtmlFromDraftjsContent(itemContent);
        }
        this.props.flashcardPageItem.setItemContent(Utils.extend(this.props.flashcardPageItem.getItemContent() || {}, {
            htmlContent: htmlContent,
            isVertical: this.isVertical()
        }));
    },

    removeThisItem: function () {
        this.setState({deleteConfirmationVisible: true});
    },
    updateActiveItem: function (e) {
        e.stopPropagation();
        if (!this.props.isLearner) {
            this.props.onSelection(this.props.flashcardPageItem);
        }
    },
    onFileFailed: function () {
        this.setState({isFileNotSupported: true});
    },
    removeFileErrorMessage: function () {
        this.setState({isFileNotSupported: false});
    },
    onImageSelected: function () {
        this.cropImage(this.state.fileSelector.getFile());
    },

    cropImage: function(primaryImage){
        var me = this;
        var imageUrl = '';
        if(primaryImage instanceof File){
            imageUrl = URL.createObjectURL(primaryImage);
        } else {
            imageUrl = primaryImage;
        }
        this.props.editImage(this.props.flashcardPageItem, imageUrl, function(imageEdit){
            var files = [];
            var isPrimaryChanged = false;
            if(!!imageEdit.croppedImage){
                files.push(imageEdit.croppedImage);
            }
            if(primaryImage instanceof File){
                isPrimaryChanged = true;
                var blob = primaryImage.slice(0, primaryImage.size, primaryImage.type);
                files.push(new File([blob], 'primaryImage.{0}'.format(primaryImage.name.split('.').pop()), {type: primaryImage.type}));
            }
            if(files.length === 0){
                //set the primary image as current image
                //this happens when user wants to ignore the crop
                me.props.flashcardPageItem.setImageUrl(me.props.flashcardPageItem.itemContent.primaryImage);
                me.setState({});
                return;
            }
            Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("flashCardView.saveImageInProgress")});
            var fileUploadOperation = new Heuristix.AjaxFileUploader({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/flashcards/uploadFlashCardMedia"),
                headers: [{name: "FlashCardActivityId", value: me.props.activityId}],
                fileObj: files,
                multipleFiles: true,
                callback: function (uploadResponse) {
                    // uploadResponse.target.responseText/uploadResponse is a stringified
                    if(isPrimaryChanged){
                        me.props.flashcardPageItem.setPrimaryImageUrl(null);
                    }
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var resultString = (uploadResponse.target) ? uploadResponse.target.responseText : uploadResponse;
                    var result = JSON.parse(JSON.parse(resultString));
                    var croppedImageJson = result.length > 1 ? result[0] : result;
                    var publicProfile = {"url": croppedImageJson.url, "consumableUrl": croppedImageJson.consumableUrl};
                    me.props.flashcardPageItem.setImageUrl(publicProfile);
                    if(result.length > 1){
                        var primaryImageJson = result[1];
                        var primaryImageProfile = {"url": primaryImageJson.url, "consumableUrl": primaryImageJson.consumableUrl};
                        me.props.flashcardPageItem.setPrimaryImageUrl(primaryImageProfile)
                    }
                    me.props.updateUploadedFiles(publicProfile.url, files);
                    me.setState({});
                }
            });
            fileUploadOperation.submitRequest({
                errorHandler: function (status, statusText, responseText) {
                    var response = JSON.parse(responseText);
                    var errorMessage = Skilltron.app.ConnectivityHelper.getFileUploadErrorMessage(response);
                    Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
                }
            });
        }.bind(this));
    },

    onVideoSelected: function () {
        var videoUrl = URL.createObjectURL(this.state.fileSelector.getFile());
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("flashCardView.saveVideoInProgress")});

        var fileUploadOperation = new Heuristix.AjaxFileUploader({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/flashcards/uploadFlashCardMedia"),
            headers: [{name: "FlashCardActivityId", value: this.props.activityId}],
            fileObj: this.state.fileSelector.getFile(),
            callback: function (uploadResponse) {
                // uploadResponse.target.responseText/uploadResponse is a stringified
                Skilltron.app.AppHelper.hideLoadingMask();
                var resultString = (uploadResponse.target) ? uploadResponse.target.responseText : uploadResponse;
                var result = JSON.parse(JSON.parse(resultString));
                var publicProfile = {"url": result.url, "consumableUrl": result.consumableUrl};
                var itemContent = me.props.flashcardPageItem.getItemContent() || {};
                var thumbnailConsumableUrl = result.thumbnailConsumableUrl;
                var thumbnailUrl = result.thumbnailUrl;
                me.props.flashcardPageItem.setVideoUrl(publicProfile);
                me.props.flashcardPageItem.setItemContent(Utils.extend(itemContent, {
                    thumbnailUrl: thumbnailUrl,
                    thumbnailConsumableUrl: thumbnailConsumableUrl
                }));
                me.props.updateUploadedFiles(me.props.pageId, me.state.fileSelector.getFile());
                me.setState({}, function () {
                    me.initializeFlowplayer(publicProfile.consumableUrl);
                });
            }
        });
        fileUploadOperation.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                var response = JSON.parse(responseText);
                var errorMessage = Skilltron.app.ConnectivityHelper.getFileUploadErrorMessage(response);
                Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
            }
        });
    },
    cancelDeletion: function () {
        this.setState({deleteConfirmationVisible: false});
    },
    deleteCurrentItem: function () {
        this.props.onDeletion(this.props.flashcardPageItem);
    },

    displayDeleteConfirmation: function () {
        var toRender = "";
        if (this.state.deleteConfirmationVisible) {
            toRender = (
                <SkilltronUI.util.LocalizedOverlay>
                    <div className="module-buttons-container">
                        <div
                            className="heading-text">{S.getLocaleText("flashCardView.removeItemConfirmationText")}</div>
                        <AppButton buttonLabel="common.yesButton"
                                   buttonCls="text-uppercase "
                                   buttonIconCls="icon-okay"
                                   clickHandler={this.deleteCurrentItem} uniqueId={1756101882574}/>
                        <AppButton buttonLabel="common.noButton"
                                   buttonCls="text-uppercase negative-button"
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={this.cancelDeletion} uniqueId={1756101897674}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },
    displayFileNotSupportedMessage: function () {
        var toRender = "";
        if (this.state.isFileNotSupported) {
            toRender = (
                <SkilltronUI.util.LocalizedOverlay>
                    <div className="module-buttons-container">
                        <div className="heading-text">{S.getLocaleText("flashCardView.fileNotSupported")}</div>
                        <AppButton buttonLabel="ok"
                                   buttonCls="text-uppercase secondary-button"
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={this.removeFileErrorMessage} uniqueId={1756101917095}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    handleContentChange: function (editorContent) {
        let itemMetaData = this.props.flashcardPageItem.getItemMetaData();
        this.props.flashcardPageItem.setItemContent(Utils.extend(this.props.flashcardPageItem.getItemContent() || {}, {
            htmlContent: editorContent
        }));
        this.props.flashcardPageItem.setItemMetaData(Utils.extend(itemMetaData || {}, {
            editVersion: new Date().valueOf(),
            explanationEditVersion: itemMetaData?.explanationEditVersion
        }));
    },

    getTextFont: function () {
        function luminanace(r, g, b) {
            var a = [r, g, b].map(function (v) {
                v /= 255;
                return v <= 0.03928
                    ? v / 12.92
                    : Math.pow( (v + 0.055) / 1.055, 2.4 );
            });
            return a[0] * 0.2126 + a[1] * 0.7152 + a[2] * 0.0722;
        }
        var rgbForBg = this.props.themeBackgroundColor.match(/^rgb\((\d+),\s*(\d+),\s*(\d+)\)$/);
        var rgbForFont = this.props.themeColor.match(/^rgb\((\d+),\s*(\d+),\s*(\d+)\)$/);

        if((luminanace(255, 255, 255) + 0.05) / (luminanace(rgbForFont[1], rgbForFont[2], rgbForFont[3]) + 0.05) > (luminanace(255, 255, 255) + 0.05) / (luminanace(rgbForBg[1], rgbForBg[2], rgbForBg[3]) + 0.05)) {
            return this.props.themeColor;
        } else {
            return this.props.themeBackgroundColor;
        }
    },


    getRgbFromHex: function (hex) {
        var result = /^#?([a-f\d]{2})([a-f\d]{2})([a-f\d]{2})$/i.exec(hex);
        return result ? [parseInt(result[1], 16) , parseInt(result[2], 16) , parseInt(result[3], 16)] : [0,0,0];
    }

});
