Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");


SkilltronUI.util.FeaturesWalkThrough = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object,
        slidesConfig: React.PropTypes.any,
        userContext: React.PropTypes.number,
        onDone: React.PropTypes.func

    },
    getInitialState: function () {
        return {
            slideIndex: 0,
            prevSlideIndex: 0,
            enableNextButton: true,
            slidesConfig: this.props.slidesConfig,
            showThumbnailForVideo: true,
            cosmosAccessToken: null
        };
    },
    getDefaultProps: function () {
        return {
            ctrCls: "",
            slidesConfig: [],
            onDone: Utils.emptyFn
        };
    },
    componentDidMount: function () {
        var slides = this.props.slidesConfig.slides;
        if (slides[0].video) {
            this.renderVideoInstance(slides[0], 0);
        }
        //  this.getAccessTokenForCosmos();
    },
    getAccessTokenForCosmos: function () {
        var me = this;
        var getAccessTokenForCosmos = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/learntron/getTokenForCosmosHelper/{0}".format(new Date().valueOf())),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                me.setState({
                    cosmosAccessToken: JSON.parse(data)
                });
            }
        });
        getAccessTokenForCosmos.submitRequest();

    },
    handleSlide: function (index) {
        if (this.flowplayerInstance) {
            this.flowplayerInstance.shutdown();
            this.flowplayerInstance = null;
        }
        this.setState({
            slideIndex: index,
            showThumbnailForVideo: true,
            prevSlideIndex: this.state.slideIndex
        }, function () {
            var slides = this.props.slidesConfig.slides;
            if (slides[index].video) {
                this.renderVideoInstance(slides[index], index)
            } else {
                this.setState({
                    enableNextButton: true
                })
            }
        })
    },
    renderVideoInstance: function (slide, index) {
        this.flowplayerInstance = flowplayer("#player_{0}".format(index), {
            clip: {
                hlsjs: {
                    safari: true
                },
                sources: [{
                    type: (slide.videoType || "video/mp4"),
                    src: slide.video
                }]
            },
            key: Skilltron.app.AppHelper.getFlowPlayerKey(),
            embed: false,
            share: false,
            keyboard: false
        });
        if (slide.videoThumbnailUrl) {
            this.flowplayerInstance.bind("resume", this.removeThumbnail)
        }
        if (this.props.slidesConfig.allowNextOnVideoCompletion && !slide.isCompleted) {
            this.flowplayerInstance.bind("finish", this.toEnableNextButton);
            this.setState({
                enableNextButton: false
            })
        }
    },
    toEnableNextButton: function () {
        var slidesConfig = this.state.slidesConfig;
        slidesConfig.slides[this.state.slideIndex].isCompleted = true;
        this.setState({
            enableNextButton: true,
            slidesConfig: slidesConfig
        })
    },
    removeThumbnail: function () {
        if (this.state.showThumbnailForVideo) {
            this.setState({
                showThumbnailForVideo: false
            })
        }
    },
    saveDataToCosmos: function () {
        // var me = this;
        // var appUser = this.props.user;
        // var dataToInsert = {
        //     "userId": appUser.userId,
        //     "userName": appUser.userName,
        //     "dbPointer": appUser.dbPointer.toLowerCase(),
        //     "completedOn": moment().toISOString(),
        //     "version": "2.2.4",
        //     "partitionKey": 1005,
        //     "documentType": 15,
        //     "clientIdentifier": appUser.dbPointer.toLowerCase()
        // };
        // if (me.state.cosmosAccessToken) {
        //     var insertDataToCosmos = new Heuristix.AjaxCaller({
        //         serviceUrl: "https://cosmoshelperfunctionapp.azurewebsites.net/api/InsertDocument?code=LizqFhJHqdSJm6G41DNzd7u8lIz5saqdktbAmvaAIPBvQJgArRPXpA==",
        //         callType: Heuristix.AjaxCaller.MethodTypes.POST,
        //         parameterString: JSON.stringify({data: dataToInsert}),
        //         isAnonymous: true,
        //         headers: [{name: "function-token", value: me.state.cosmosAccessToken}],
        //         callback: function (response) {
        //             if (response) {
        //                 console.log(response);
        //             }
        //         }
        //     });
        //     insertDataToCosmos.submitRequest();
        // }
        //  this.props.onDone();
    },
    render: function () {
        var slidesConfig = this.state.slidesConfig, allSlides = this.state.slidesConfig.slides,
            totalSlides = allSlides.length, slides = [];
        allSlides.forEach(function (slide, i) {
            var firstSlide = (i === 0);
            var lastSlide = (i + 1 === totalSlides);
            var walkThroughBtn = firstSlide ? (<div className={"walkthrough-btns"}>
                <AppButton buttonLabel={S.getLocaleText("walkthrough.remainMeLaterLabel")} buttonCls={"secondary-button"}
                    clickHandler={this.props.onClose} />
                <AppButton buttonLabel={slide.btnLabel || S.getLocaleText("walkthrough.seeHowItWorksLabel")} buttonCls={""}
                           clickHandler={this.handleSlide.bind(null, i + 1)}/>
            </div>) : null;
            var content = [];
            var title = slide.title;
            var previewText = slide.message && !firstSlide ? (<div key={"previewText"} className={"preview-text"}>
                {slide.message}
            </div>) : null;
            if (firstSlide) {
                if (title) {
                    title = title.format(this.props.user.firstName, this.props.user.lastName)
                }
                content.push(<div key={"pinktext"} className={"pink-text"}>{slide.orientationTitle}</div>)
                content.push(<div key={"violettext"} className={"violet-text"}>{slide.message}</div>)
            }
            if (slide.image) {
                content.push(<div key={"prevImage"} className={"preview-img"}
                                  style={{backgroundImage: 'url({0})'.format(slide.image)}}/>)
                content.push(previewText);
            } else if (slide.video) {
                content.push(<div key={"previewVideo"} className={"preview-video-wrapper"}>
                    {(slide.videoThumbnailUrl && this.state.showThumbnailForVideo) &&
                    <div className={"preview-img"}
                         style={{backgroundImage: 'url({0})'.format(slide.videoThumbnailUrl)}}/>}
                    <div className={"preview-video"} id={"player_{0}".format(i)}>

                    </div>
                </div>)
                content.push(previewText);
            }
            var headerClassName = firstSlide ? "welcome-learner" : "walkthrough-intro-header";
            var contentClassName = firstSlide ? "welcome-content" : "preview-content";
            var wrapperClassName = firstSlide ? "" : "walkthrough-content";
            slides.push(<div key={"slides_" + i}
                             className={"slideContent {0} {1}".format((i + 1 === totalSlides) ? "last-slide" : "", wrapperClassName)}>
                <div className={"walkthrough-header {0}".format(headerClassName)}>
                    {title}
                </div>
                <div className={contentClassName}>
                    {content}
                </div>
                {walkThroughBtn}
            </div>)
        }, this);
        var slideStyle = {
            width: (totalSlides * 100) + '%',
            transform: "translateX(-{0}%)".format(this.state.slideIndex * (100 / totalSlides))
        };
        var isCurrentSlideTheFirst = (this.state.slideIndex === 0);
        var isCurrentSlideTheStartingSlide = (this.state.slideIndex === 1 && this.state.prevSlideIndex === 0);
        var isCurrentSlideTheLast = (this.state.slideIndex + 1 === totalSlides);
        var prevBtn = !isCurrentSlideTheFirst ? (<AppButton buttonCls="nav-walkthrough prev-nav" buttonLabel=""
                                                            buttonIconCls="icon-next-resp"
                                                            clickHandler={this.handleSlide.bind(null, this.state.slideIndex - 1)}
                                                            isNewIcon={true}/>) : null;
        var nextBtn = !isCurrentSlideTheLast && !isCurrentSlideTheFirst ? (
            <AppButton buttonCls="nav-walkthrough next-nav" buttonLabel=""
                       buttonIconCls="icon-next-resp"
                       disabled={!this.state.enableNextButton}
                       clickHandler={this.handleSlide.bind(null, this.state.slideIndex + 1)}
                       isNewIcon={true}/>) : null;

        var skipButton = slidesConfig.dismissable && !isCurrentSlideTheFirst ? (
            <AppButton buttonCls="skip-btn secondary-button" buttonLabel={S.getLocaleText("walkthrough.remainMeLaterLabel")}
                       clickHandler={this.props.onClose}/>) : null;

        var finishButton = !isCurrentSlideTheFirst && (
            <AppButton buttonCls="show-later-btn" buttonLabel={slidesConfig.finishBtnLabel || S.getLocaleText("walkthrough.dontShowLabel")}
                clickHandler={this.props.onDone} />
        );

        var slideBg = isCurrentSlideTheFirst ? (slidesConfig.initialSlideBGImage || "Images/LearnerWalkThrough/Site_Walkthrough_01.png") :
            (slidesConfig.slideBGImage || "Images/LearnerWalkThrough/Site_Walkthrough_02.png");

        //var slideBg = slidesConfig.slidesBackgroundImage ? slidesConfig.slidesBackgroundImage : "Images/LearnerWalkThrough/Site_Walkthrough_02.svg";

        return (
            <SkilltronUI.util.LocalizedOverlay ctrCls={"learner-walk-through {0}".format(this.props.ctrCls)}>
                <ReactCSSTransitionGroup transitionName="learner-walk-through-animation" transitionAppear={true}
                                         transitionAppearTimeout={700} transitionEnterTimeout={700}
                                         transitionLeaveTimeout={700}>
                    <div className="user-alert full-height">
                        <div className={"slides"}>
                            <div
                                className={"slide {0} {1}".format(isCurrentSlideTheFirst ? "welcome-slide" : "", isCurrentSlideTheStartingSlide ? "start-slide" : "")}
                                style={{backgroundImage: "url({0})".format(slideBg)}}>
                                {prevBtn}
                                <div className={"slide-inner-container"}>
                                    <div className={"slide-inner-content"} style={slideStyle}>
                                        {slides}
                                    </div>
                                    <div className={"action-buttons"}>
                                        {skipButton}
                                        {finishButton}
                                    </div>
                                </div>
                                {nextBtn}

                            </div>
                        </div>
                    </div>
                </ReactCSSTransitionGroup>
            </SkilltronUI.util.LocalizedOverlay>
        )
    }
});