Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.FlashcardPageItemView = React.createClass({
    propTypes: {
        flashcardPageItem:React.PropTypes.object,
        onSelection:React.PropTypes.func,
        isActive:React.PropTypes.bool,
        isLearner:React.PropTypes.bool,
        onDeletion:React.PropTypes.func,
        activityId:React.PropTypes.number
    },

    getDefaultProps: function () {
        return {
            isActive:false,
            isLearner:true,
            onDeletion:Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            deleteConfirmationVisible:false,
            isFileNotSupported:false,
            itemBackgroundColor:'transparent'
        };
    },

    componentDidMount:function(){
        if(this.props.flashcardPageItem.itemType === Skilltron.model.flashcard.FlashcardPageItem.TYPE.TEXT){
            // this.editorLoaded();
            var bgColor = this.props.flashcardPageItem.getBackgroundColor();
            this.setState({itemBackgroundColor:bgColor});

        }else if(this.props.flashcardPageItem.itemType === Skilltron.model.flashcard.FlashcardPageItem.TYPE.IMAGE){
            var imageUrl = this.props.flashcardPageItem.getImageUrl();
            if(imageUrl === ""){
                var fileSelector  = new Skilltron.ui.file.LocalFileSelector(
                    {
                        allowedFileTypes:["jpeg","jpg","png"],
                        onFileSelectChange: this.onImageSelected,
                        onFileSelectionFailed:this.onFileFailed
                    }
                );
                fileSelector.openFileBrowser();
                this.setState({fileSelector:fileSelector});
            }
        } else if(this.props.flashcardPageItem.itemType === Skilltron.model.flashcard.FlashcardPageItem.TYPE.VIDEO){
            var videoUrl = this.props.flashcardPageItem.getVideoUrl();
            if(videoUrl === ""){
                var fileSelector  = new Skilltron.ui.file.LocalFileSelector(
                    {
                        allowedFileTypes:["mp4"],
                        onFileSelectChange: this.onVideoSelected,
                        onFileSelectionFailed:this.onFileFailed
                    }
                );
                fileSelector.openFileBrowser();
                this.setState({fileSelector:fileSelector});
            }else{
                this.initializeFlowplayer(videoUrl);
            }
        }
    },

    initializeFlowplayer:function(videoUrl){
        var videoType = videoUrl.split('?')[0].split(".").pop().toLowerCase();
        if (videoType == "m3u8") {
            videoType = "application/x-mpegurl";
        } else {
            videoType = "video/{0}".format(videoType);
        }

        var sources = [];
        sources.push({type: videoType, src: videoUrl});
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
            share:false,
            keyboard: false
        });
    },

    componentWillUpdate: function(nextProps, nextState){
        if(this.props.isActive && !nextProps.isActive && this.props.flashcardPageItem.itemType === Skilltron.model.flashcard.FlashcardPageItem.TYPE.TEXT){
            // save value to model Class
            var editorContent = this.refs["pageItemEditor"].getEditorContentDefinition();
            this.refs["pageItemEditor"].closeModal();
            editorContent.backgroundColor = this.state.itemBackgroundColor;
            this.props.flashcardPageItem.setItemContent(editorContent);
        }
    },

    insertImage:function(){
        this.state.fileSelector.openFileBrowser();
    },


    render: function () {
        var flashItemCls = "flashcard-page-item", toRender =  "",customStyle={};
        if(this.props.flashcardPageItem.itemType === Skilltron.model.flashcard.FlashcardPageItem.TYPE.TEXT){
            toRender = this.getEditor();
            customStyle = {
               backgroundColor:this.state.itemBackgroundColor
           };
        }else if(this.props.flashcardPageItem.itemType === Skilltron.model.flashcard.FlashcardPageItem.TYPE.IMAGE){
            flashItemCls += " image-item ";
            var imageUrl = this.props.flashcardPageItem.getImageUrl();
            if(imageUrl === ""){
                flashItemCls += " source-not-selected ";
                // render placeholder
                if(this.state.fileSelector){
                    toRender = (
                        <AppButton buttonIconCls="icon-image-item" buttonLabel={S.getLocaleText("flashCardView.addImageButtonLabelTwo")} buttonCls="add-image-button" clickHandler={this.insertImage}/>
                    );
                }
            }else{
                toRender = <SkilltronUI.util.SlickImage ctrCls="preview-image" imageUrl={imageUrl} />;
            }
        }else{
            flashItemCls += " video-item ";
            var videoUrl = this.props.flashcardPageItem.getVideoUrl();
            if(videoUrl === ""){
                // render placeholder
                flashItemCls += " source-not-selected ";
                if(this.state.fileSelector){
                    toRender = (
                        <AppButton buttonIconCls="icon-video" buttonLabel={S.getLocaleText("flashCardView.addVideoButtonLabelTwo")} buttonCls="add-image-button" clickHandler={this.insertImage}/>
                    );
                }
            }else{
                // render video
                var playerId = "flowplayerEl-{0}".format(this.props.flashcardPageItem.pageItemId);
                toRender = (
                    <div className={"flowplayer fixed-controls no-toggle video-activity-element "} id={playerId}
                         ref="flowplayerRef"/>
                )
            }
        }
        var deleteButton = "";
        if(this.props.isActive){
            flashItemCls += " active";
            deleteButton = <AppButton buttonIconCls="icon-close-delete"
                                      buttonCls="icon-delete secondary-button" clickHandler={this.removeThisItem}/>
        }
        return(
            <div className={flashItemCls} onClick={this.updateActiveItem} style={customStyle}>
                {toRender}
                {deleteButton}
                {this.displayDeleteConfirmation()}
                {this.displayFileNotSupportedMessage()}
            </div>
        );
    },

    getEditor: function(){
        return(
            <SkilltronUI.util.RichTextEditor
                rawDataForEditor={this.props.flashcardPageItem.getTextValue()}
                placeholderText={S.getLocaleText("flashCardView.textPlaceHolder")}
                hideStylingOptions={true}
                disabled={this.props.isLearner}
                ref="pageItemEditor"
                isActive={this.props.isActive}
                onBackgroundColorChange={this.setItemBackgroundColor}
                key={this.props.flashcardPageItem.pageItemId}/>
        )
    },
    setItemBackgroundColor:function(colorValue) {
        this.setState({itemBackgroundColor:colorValue});
    },
    removeThisItem:function(){
        this.setState({deleteConfirmationVisible:true});
    },
    updateActiveItem: function(e){
        e.stopPropagation();
        if(!this.props.isLearner){
            this.props.onSelection(this.props.flashcardPageItem);
        }
    },
    onFileFailed:function(){
        this.setState({isFileNotSupported:true});
    },
    removeFileErrorMessage:function () {
        this.setState({isFileNotSupported:false});
    },
    onImageSelected: function () {
        var imageUrl = URL.createObjectURL(this.state.fileSelector.getFile());
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("flashCardView.saveImageInProgress")});

        var fileUploadOperation = new Heuristix.AjaxFileUploader({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/flashcards/uploadFlashCardMedia"),
            headers:[{ name: "FlashCardActivityId", value: this.props.activityId }],
            fileObj: this.state.fileSelector.getFile(),
            callback: function (uploadResponse) {
                // uploadResponse.target.responseText/uploadResponse is a stringified
                Skilltron.app.AppHelper.hideLoadingMask();
                var resultString = (uploadResponse.target) ? uploadResponse.target.responseText : uploadResponse;
                var result = JSON.parse(JSON.parse(resultString));
                var publicProfile = {"url": result.url, "consumableUrl": result.consumableUrl};
                me.props.flashcardPageItem.setImageUrl(publicProfile);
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


    },
    onVideoSelected: function () {
        var videoUrl = URL.createObjectURL(this.state.fileSelector.getFile());
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("flashCardView.saveVideoInProgress")});

        var fileUploadOperation = new Heuristix.AjaxFileUploader({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/flashcards/uploadFlashCardMedia"),
            headers:[{ name: "FlashCardActivityId", value: this.props.activityId }],
            fileObj: this.state.fileSelector.getFile(),
            callback: function (uploadResponse) {
                // uploadResponse.target.responseText/uploadResponse is a stringified
                Skilltron.app.AppHelper.hideLoadingMask();
                var resultString = (uploadResponse.target) ? uploadResponse.target.responseText : uploadResponse;
                var result = JSON.parse(JSON.parse(resultString));
                var publicProfile = {"url": result.url, "consumableUrl": result.consumableUrl};
                me.props.flashcardPageItem.setVideoUrl(publicProfile);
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
    cancelDeletion:function(){
        this.setState({deleteConfirmationVisible:false});
    },
    deleteCurrentItem:function(){
        this.props.onDeletion(this.props.flashcardPageItem);
    },

    displayDeleteConfirmation: function () {
        var toRender = "";
        if (this.state.deleteConfirmationVisible) {
            toRender = (
                <SkilltronUI.util.LocalizedOverlay>
                    <div className="module-buttons-container">
                        <div className="heading-text">{S.getLocaleText("flashCardView.removeItemConfirmationText")}</div>
                        <AppButton buttonLabel="common.yesButton"
                                   buttonCls="text-uppercase action"
                                   buttonIconCls="icon-okay"
                                   clickHandler={this.deleteCurrentItem}/>
                        <AppButton buttonLabel="common.noButton"
                                   buttonCls="text-uppercase secondary-button"
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={this.cancelDeletion}/>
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
                                   clickHandler={this.removeFileErrorMessage}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    }

});
