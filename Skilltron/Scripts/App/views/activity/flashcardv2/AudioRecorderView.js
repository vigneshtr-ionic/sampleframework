Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.AudioRecorderView = React.createClass({
    propTypes: {
        onSave: React.PropTypes.func,
        user: React.PropTypes.object,
        activityId: React.PropTypes.number,
        onCancel: React.PropTypes.func,
        maxRecordingDurationInSecs: React.PropTypes.number //in seconds
    },

    getDefaultProps: function () {
        return {
            onSave: Utils.emptyFn,
            onCancel: Utils.emptyFn,
            user: {},
            maxRecordingDurationInSecs: 30 // 30 seconds
        }
    },

    getInitialState: function(){
        return {
            audioBlob: null,
            saving: false,
            audioDuration: 0
        }
    },

    render: function(){
        return (
            <div className="audrec-popup-overlay">
                <div className="audrec-popup-container">
                    <AppButton buttonCls="popup-close-button" 
                        buttonIconCls="icon-wrong" 
                        clickHandler={this.props.onCancel}/>
                    <span className="audrec-title">{S.getLocaleText("flashCardView.audioRecorderTitle")}</span>
                    <div className="audrec-content">
                        <SkilltronUI.view.buzz.CaptureVideo 
                            mediaType={Skilltron.model.MediaTypes.AUDIO}
                            //onStartRecord={this.onStartRecord}
                            onStop={this.stopRecording}
                            onDismiss={this.props.onCancel}
                            timerSecs={this.props.maxRecordingDurationInSecs}/>
                    </div>
                    <div className="audrec-action-buttons">
                        <AppButton  buttonCls="secondary-button"
                                    buttonLabel="common.cancelButton"
                                    clickHandler={this.props.onCancel}/>
                        
                        <AppButton  buttonLabel={this.state.saving ? "flashCardView.saveAudioInProgress" : "flashCardView.saveAndAddButtonLabel"}
                                    disabled={this.state.audioBlob == null || this.state.saving}
                                    clickHandler={this.saveAudio}/>

                    </div>
                </div>
                <SkilltronUI.util.ResumableJS 
                    ref={"audioUpload"} 
                    onUploadComplete={this.onAudioUploaded} 
                    contextType={Skilltron.model.FileProcessing.FileContextTypes.FILE_ATTACHEMENT}>
                </SkilltronUI.util.ResumableJS>
            </div>
        )
    },

    saveAudio: function(){
        this.setState({   
            saving: true  
        });
        var audioFile = new File([this.state.audioBlob], "Recorded_Audio_{0}.mp3".format(new Date().valueOf()));
        this.refs.audioUpload.addFile(audioFile);
    },

    onAudioUploaded: function(uploadResponse){
        this.props.onSave({
            url: uploadResponse.url,
            consumableUrl: uploadResponse.consumableUrl,
            filename: uploadResponse.fileName,
            duration: this.state.audioDuration
        });
        this.setState({
            saving: false
        })
    },

    stopRecording: function(blob, audioDuration){
        this.setState({
            audioBlob: blob,
            audioDuration: audioDuration
        });
    }
});