Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.FlashcardImageCropperView = React.createClass({
    propTypes: {
        imageUrl: React.PropTypes.string,
        user: React.PropTypes.object,
        onSave: React.PropTypes.func,
        onCancel: React.PropTypes.func,
        onIgnoreCrop: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onSave: Utils.emptyFn,
            onCancel: Utils.emptyFn,
            onIgnoreCrop: Utils.emptyFn
        }
    },

    getInitialState: function(){
        return {
            croppedImage: null
        }
    },

    render: function(){
        return (
            <div className="ic-popup-overlay">
                <div className="ic-popup-container">
                    <span className="ic-title">{S.getLocaleText("flashCardView.cropImageLabel")}</span>
                    <SkilltronUI.util.ImageSelectorAndCropper
                        label={S.getLocaleText("flashCardView.cropImagetoDesiredSizeLabel")}
                        defaultImageUrl={this.props.imageUrl}
                        ctrCls={"input-item"}
                        onReady={this.storeCroppedImage}
                        onImageError={this.props.onCancel}
                        limitCropAreaToImage={false}
                        toIncludeImageRotateOption={true}
                        autoCropArea={1}/>
                    <div className="ic-action-buttons">
                        <AppButton  buttonCls="ic-cancel secondary-button"
                                    buttonLabel="flashCardView.ignoreCropandSaveLabel"
                                    clickHandler={this.props.onIgnoreCrop}/>
                        <AppButton  buttonCls="ic-save"
                                    buttonLabel="flashCardView.cropAndSaveLabel"
                                    disbaled={this.state.croppedImage === null}
                                    clickHandler={this.saveImage}/>
                        <AppButton  buttonCls="ic-cancel secondary-button"
                                    buttonLabel="common.cancelButton"
                                    clickHandler={this.props.onCancel}/>
                    </div>
                </div>
            </div>
        );
    },

    dataURLtoFile: function(dataurl) {
        var arr = dataurl.split(','), mime = arr[0].match(/:(.*?);/)[1],
            bstr = atob(arr[1]), n = bstr.length, u8arr = new Uint8Array(n);
        while(n--){
            u8arr[n] = bstr.charCodeAt(n);
        }
        return new File([u8arr], "croppedImage.png", {type:mime});
    },

    saveImage: function(){
        this.props.onSave(this.dataURLtoFile(this.state.croppedImage));
    },

    storeCroppedImage: function(image){
        this.setState({
            croppedImage: image
        });
    }
});
