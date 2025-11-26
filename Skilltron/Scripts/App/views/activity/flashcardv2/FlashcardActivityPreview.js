Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

var Devices = [
    {
        get name() { return S.getLocaleText("flashCardView.devices.small") },
        size: {
            width: 356,
            height: 664
        },
        bezelSize: {
            top: 50,
            right: 18,
            bottom: 46,
            left: 18
        },
        imageUrl: "https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/FlashcardAssets/Small_Bezels_320x568.png"
    },{
        get name() { return S.getLocaleText("flashCardView.devices.medium") },
        size: {
            width: 418,
            height: 780
        },
        bezelSize: {
            top: 57,
            right: 21,
            bottom: 57,
            left: 22
        },
        imageUrl: "https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/FlashcardAssets/Medium_Bezels_375x667.png"
    },{
        get name() { return S.getLocaleText("flashCardView.devices.large") },
        size: {
            width: 454,
            height: 844
        },
        bezelSize: {
            top: 56,
            right: 20,
            bottom: 55,
            left: 22
        },
        imageUrl: " https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/FlashcardAssets/Large_Bezels_411x731.png"
    }
];

var ScreenScaleOptions = [0.5, 0.75, 1, 1.15, 1.25];

SkilltronUI.view.FlashcardActivityPreview = React.createClass({
    propTypes: {
        flashActivity: React.PropTypes.object,
        ctrCls: React.PropTypes.string,
        activityId: React.PropTypes.number,
        user:  React.PropTypes.object,
        theme: React.PropTypes.string,
        themeColor: React.PropTypes.string,
        themeBackgroundColor: React.PropTypes.string,
        onQuestionSubmit: React.PropTypes.func,
        onClose: React.PropTypes.func,
        startPageIndex: React.PropTypes.number
    },

    getDefaultProps: function(){
        return {
            flashActivity: {},
            activityId: 0,
            ctrCls:"",
            user:  {},
            theme: '',
            themeColor: '',
            themeBackgroundColor: '',
            onQuestionSubmit: Utils.emptyFn,
            onClose: Utils.emptyFn,
            startPageIndex: 0
        };
    },

    getInitialState: function(){
        return {
            currentPageIndex: this.props.startPageIndex,
            selectedDevice: Devices[Devices.length - 1],
            selectedScale: 1,
            pageInputValue: this.props.startPageIndex + 1
        };
    },

    componentDidMount: function(){
        this.autoScaleToFit();
    },

    autoScaleToFit: function(){
        var viewHeight = document.querySelector('.full-screen-preview').clientHeight;
        var deviceHeight = this.state.selectedDevice.size.height;
        //set scale to best fit the device
        var desiredScale = viewHeight / deviceHeight;
        var scale = ScreenScaleOptions.reduce(function(p, c){ return Math.max(p,c);}, 0);
        var minDiff = 1;
        if(desiredScale > 1){
            scale = 1;
        }else{
            ScreenScaleOptions.forEach(function(s){
                if(minDiff > Math.abs(desiredScale - s) && s <= desiredScale){
                    minDiff = Math.abs(desiredScale - s);
                    scale = s;
                }
            });
        }
        this.setState({
            selectedScale: scale
        });
    },

    changeDevice: function(device){
        this.setState({
            selectedDevice: device
        }, this.autoScaleToFit);
    },

    changeScale: function(scale){
        this.setState({
            selectedScale: scale
        })
    },

    setPageInputValue: function(event){
        this.setState({
            pageInputValue: event.target.value
        })
    },

    updatePageIndex: function(){
        if(isNaN(this.state.pageInputValue) || this.state.pageInputValue.toString().trim() == ''){
            this.setState({
                pageInputValue: this.state.currentPageIndex + 1
            });
        }else{
            var totalPages = this.props.flashActivity.flashcardPages.length;
            var index = Math.min(Math.max(parseInt(this.state.pageInputValue) - 1, 0), totalPages - 1);
            this.setState({
                pageInputValue: index + 1,
                currentPageIndex: index
            });
        }
    },

    updatePageIndexOnEnter: function(event){
        if(event.charCode === 13){
            this.updatePageIndex();
        }
    },

    render: function(){
        var device = this.state.selectedDevice;
        var scale = this.state.selectedScale;
        return (
            <div className={"flashcard-preview-container full-screen-preview {0}".format(this.props.ctrCls)}>
                <div className="flashcard-preview-container-overlay"></div>
                <div className="flashcard-preview-inner-container">
                <AppButton buttonCls="popup-close-button" 
                           buttonIconCls="icon-wrong" 
                           clickHandler={this.props.onClose}/>
                    <div className="flashcard-preview-controls-container">
                        <AppButton  buttonLabel={S.getLocaleText("flashCardView.closePreviewLabel")} buttonCls="back-button" buttonIconCls="icon-back" clickHandler={this.props.onClose}/>
                        <div className="preview-option-selector">
                            <div className="selected-option">{device.name}</div>
                            <ul className="options">
                                {
                                    Devices.filter(function(d){
                                        return d.name != device.name;
                                    })
                                    .map(function(d){
                                        return (
                                            <li onClick={this.changeDevice.bind(null, d)}>{d.name}</li>
                                        );
                                    }, this)
                                }
                            </ul>
                        </div>
                        <div className="preview-option-selector">
                            <div className="selected-option">{Math.round(scale * 100)}%</div>
                            <ul className="options">
                                {
                                    ScreenScaleOptions.filter(function(s){
                                        return s != scale;
                                    }).map(function(d){
                                        return (
                                            <li onClick={this.changeScale.bind(null, d)}>{Math.round(d * 100)}%</li>
                                        );
                                    }, this)
                                }
                            </ul>
                        </div>
                        <div className="flashcard-page-details">
                            <input  onChange={this.setPageInputValue} 
                                    value={this.state.pageInputValue}
                                    onBlur={this.updatePageIndex}
                                    onKeyPress={this.updatePageIndexOnEnter}/>
                            <span> / {this.props.flashActivity.flashcardPages.length}</span>
                        </div>
                    </div>
                    <SkilltronUI.view.FlashcardActivityPreviewDevice
                        key={"preview"}
                        ctrCls={this.props.previewLayout}
                        flashActivity={this.props.flashActivity}
                        activityId={this.props.activityId}
                        user={this.props.user}
                        theme={this.props.theme}
                        themeColor={this.props.themeColor}
                        themeBackgroundColor={this.props.themeBackgroundColor}
                        previewLayout={this.props.previewLayout}
                        onQuestionSubmit={this.props.onQuestionSubmit}
                        selectedDevice={this.state.selectedDevice}
                        selectedScale={this.state.selectedScale}
                        currentPageIndex={this.state.currentPageIndex}
                        onPageNavigate={this.setCurrentPage}
                    />
                </div>
            </div>
        );
    },

    setCurrentPage: function (index) {
        this.setState({
            pageInputValue: index + 1,
            currentPageIndex: index
        });
    }





});