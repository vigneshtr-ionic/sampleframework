Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");
SkilltronUI.view.FlashcardActivityPreviewDevice = React.createClass({
    propTypes: {
        flashActivity: React.PropTypes.object,
        ctrCls: React.PropTypes.string,
        activityId: React.PropTypes.number,
        user: React.PropTypes.object,
        theme: React.PropTypes.string,
        themeColor: React.PropTypes.string,
        selectedDevice: React.PropTypes.object,
        themeBackgroundColor: React.PropTypes.string,
        onQuestionSubmit: React.PropTypes.func,
        onPageNavigate: React.PropTypes.func,
        currentPageIndex: React.PropTypes.number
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
            onPageNavigate: Utils.emptyFn,
            startPageIndex: 0
        };
    },

    getInitialState: function(){
        return {
            currentPageIndex: this.props.currentPageIndex,
            selectedDevice: this.props.selectedDevice,
            selectedScale: this.props.selectedScale
        };
    },


    componentWillReceiveProps: function (nextProps) {
        if (this.props.currentPageIndex !== nextProps.currentPageIndex) {
            this.setState({
                currentPageIndex: nextProps.currentPageIndex
            })
        }
        if (this.props.selectedDevice !== nextProps.selectedDevice) {
            this.setState({
                selectedDevice: nextProps.selectedDevice
            })
        }
        if (this.props.selectedScale !== nextProps.selectedScale) {
            this.setState({
                selectedScale: nextProps.selectedScale
            })
        }
    },

    showPrevFlashcard: function() {
        var index  = this.state.currentPageIndex - 1;
        this.setState({
            currentPageIndex: index
        },this.props.onPageNavigate.bind(null,index));
    },

    showNextFlashcard: function() {
        var index = Math.min(this.state.currentPageIndex + 1, this.props.flashActivity.flashcardPages.length - 1)
        this.setState({
            currentPageIndex: index
        },this.props.onPageNavigate.bind(null,index));
    },

    onPreviewPageSlide: function(index){
        this.setState({
            currentPageIndex: index
        },this.props.onPageNavigate.bind(null,index));
    },

    getPreviewContent: function(){
        return (
            <SwipeableViews enableMouseEvents={true} onChangeIndex={this.onPreviewPageSlide}
                            disabled={true}
                            index={this.state.currentPageIndex || 0}
                            style={{height: "100%"}}
                            slideStyle={{height: "100%"}}>
                {
                    this.props.flashActivity.flashcardPages.map(function (page, index) {
                        return (
                            <SkilltronUI.view.FlashcardActivityPageViewV2
                                key={page.pageId}
                                activityId={this.props.activityId}
                                canEdit={false}
                                user={this.props.user}
                                isLearner={true}
                                flashActivity={this.props.flashActivity}
                                flashCardPage={page}
                                activePageIndex={index}
                                isPageActive={this.state.currentPageIndex === index}
                                theme={this.props.theme}
                                themeBackgroundColor={this.props.themeBackgroundColor}
                                previewLayout={this.props.previewLayout}
                                canAnimate={false}
                                isQuickPreview={true}
                                isItemsToBeLoaded={this.checkIfItemToBeLoaded(this.state.currentPageIndex)}
                                themeColor={this.props.themeColor}
                                isQuizTemplate={page.pageMetaData.isQuiz()}
                                onQuestionSubmit={this.props.onQuestionSubmit}/>
                        )
                    }, this)
                }
            </SwipeableViews>
        );
    },


    render: function(){
        var device = this.state.selectedDevice;
        var scale = this.state.selectedScale;
        return (
                    <div className="flashcard-preview"
                         style={{
                             width: "{0}px".format(Math.round(device.size.width * scale) + 200) //account for page navigator
                         }}>
                        <Scrollbars className="preview-scroll-container">
                            <div className="preview-content">
                                <div className="preview-previous-button">
                                    {this.state.currentPageIndex > 0 ?
                                        <AppButton  buttonCls="show-prev-flashcard" buttonLabel=""
                                                    buttonIconCls="icon-right-arrow"
                                                    clickHandler={this.showPrevFlashcard} />
                                        : (null)
                                    }
                                </div>
                                <div className="preview">
                                    <div className="flashcard-page-preview"
                                         style={{
                                             width: "{0}px".format(Math.round(device.size.width * scale)),
                                             height: "{0}px".format(Math.round(device.size.height * scale))
                                         }}>
                                        <div className={"scaled-content"}
                                             style={{
                                                 width: "{0}px".format(device.size.width),
                                                 height: "{0}px".format(device.size.height),
                                                 padding: "{0}px {1}px {2}px {3}px".format(
                                                     device.bezelSize.top,
                                                     device.bezelSize.right,
                                                     device.bezelSize.bottom,
                                                     device.bezelSize.left
                                                 ),
                                                 WebkitTransform: "scale({0})".format(scale),
                                                 MozTransform: "scale({0})".format(scale),
                                                 msTransform: "scale({0})".format(scale),
                                                 OTransform: "scale({0})".format(scale),
                                                 transform: "scale({0})".format(scale)
                                             }}>
                                            <div className="mobile-device-image"
                                                 style={{
                                                     backgroundImage: "url({0})".format(device.imageUrl),
                                                     backgroundRepeat: "no-repeat",
                                                     backgroundPosition: "center",
                                                     backgroundSize: "contain"
                                                 }}></div>
                                            {this.getPreviewContent()}
                                        </div>
                                    </div>
                                </div>
                                <div className="preview-next-button">
                                    {this.state.currentPageIndex < this.props.flashActivity.flashcardPages.length - 1 ?
                                        <AppButton  buttonCls="show-next-flashcard" buttonLabel=""
                                                    buttonIconCls="icon-right-arrow"
                                                    clickHandler={this.showNextFlashcard} />
                                        : (null)
                                    }
                                </div>
                            </div>
                        </Scrollbars>
                    </div>
        );
    },

    checkIfItemToBeLoaded: function (index) {
        return (((index === this.state.currentPageIndex + 1) || (index === this.state.currentPageIndex - 1)))
    }

});