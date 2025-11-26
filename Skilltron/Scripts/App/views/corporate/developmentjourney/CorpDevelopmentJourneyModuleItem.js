import LearnerNavigationHelper from "../../../helpers/Learner/LearnerNavigationHelper";
import { downloadCertificate } from "../../../helpers/CertificateHelper";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.developmentjourney");

SkilltronUI.view.corporate.developmentjourney.CorpDevelopmentJourneyModuleItem = React.createClass({

    propTypes: {
        journeyData: React.PropTypes.object.isRequired,
        liveConfig: React.PropTypes.object,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        onElementUpdate: React.PropTypes.func,
        isViewAllScreen: React.PropTypes.bool,
        isExpandedView: React.PropTypes.bool,
        onExpansionChange: React.PropTypes.func
    },

    componentDidMount: function () {
        this.initiateJourneyRender();
    },

    initiateJourneyRender: function () {
        this.getCurvePath();
        $("#corp-journey-curve").children(":first").animate({
            scrollLeft: 0
        });
    },

    getDefaultProps: function () {
        return {
            user: {},
            onElementUpdate: Utils.emptyFn,
            isViewAllScreen: false,
            isExpandedView: false
        }
    },

    getInitialState: function () {
        return {
            curveParams: {},
            assignmentConfirmation: false,
            currentJourneyElement: null
        }
    },

    getCurvePath: function (isExpanded) {
        if (this.props.journeyData) {
            if (this.props.journeyData.canRenderSurvey()) {
                var surveyElement = this.props.journeyData.journeyElements.find(function (element) {
                    return element.elementType === 1;
                });
                if (typeof surveyElement === "undefined") {
                    // Element type 1 is to differentiate the survey card from other cards
                    this.props.journeyData.journeyElements = this.props.journeyData.journeyElements.concat([{elementType: 1}]);
                }
            } else {
                // Remove survey element if exists
                this.props.journeyData.journeyElements.findAndRemove(function (element) {
                    return element.elementType === 1;
                });
            }
        }
        var journeyElements = this.getStandardItemsToShow(isExpanded);
        var tickSvgPath = (
            <path
                d="M15.9,6.7,8.8,13.8a1.2,1.2,0,0,1-1.4,0L3.1,9.5a1.1,1.1,0,0,1,.2-1.4.9.9,0,0,1,1.2,0l3.6,3.6,6.4-6.4C15.4,4.4,16.7,5.8,15.9,6.7Z"
                transform={Skilltron.app.AppHelper.isRtl() ? "scale(-1, 1) translate(-20 0)" : "translate(0.2 0)"}
                fill={"#fff"}/>
        );
        if (this.props.journeyData) {
            var pathDirections = [];
            var circlePoints = [];
            var circlePointsClassName = [];
            var curveWidth = journeyElements.length * 300;
            var j = 0;
            for (var i = 0; i < journeyElements.length * 2; i++) {
                var cx = 0;
                var cy = 0;
                var sub = this.props.isViewAllScreen ? 70 : 0; // for view all screen to place status circles at left edge
                if (i === 0) {
                    cx = 130;
                    cy = this.props.isViewAllScreen ? 50 : 160;
                } else if (i % 2 === 0) {
                    cx = (i * 130) + 130;  // points are placed with a horizontal-gap of 130px (130 = half the width of a module item + paddding)
                    cy = this.props.isViewAllScreen ? 50 : Math.floor(Math.random() * (180 - 140 + 1) + 140); // 180,140 - max and min for y coordinate
                } else {
                    var xmax = i * 130 + 130;
                    var xmin = pathDirections[i - 1].x + 30;
                    var ymax = 180;
                    var ymin = 140;
                    cx = Math.floor((Math.random() * (xmax - xmin)) + xmin);
                    cy = this.props.isViewAllScreen ? 50 : Math.floor((Math.random() * (ymax - ymin)) + ymin);
                }
                /*                cx = (i) * 120 + 120;  // points are placed with a horizontal-gap of 120px (120 = half the width of a module item + paddding)
                                cy = Math.floor(Math.random()*(140-130+1)+130); // 140,130 - max and min for y coordinate*/
                var currJourneyElement = journeyElements[j];
                if (i % 2 === 0) {
                    if (currJourneyElement.elementType && currJourneyElement.elementType === 1) {
                        // circlePoints.push(<circle cx={cx-sub} cy={cy} r={"10"} key={i} className={"not-started"}
                        //                           strokeWidth="2"/>);
                        var fill = "#c92434";
                        var instyle1 = {
                            transform: "translate({0},{1})".format((cx - sub - 15) + "px", cy - 15 + "px")
                        };
                        var instyle2 = {
                            transform: "scale(1.5,1.5)"
                        };
                        circlePoints.push(
                            <g style={instyle1} key={i}>
                                <g style={instyle2}>
                                    <path d="M9.5,0A9.6,9.6,0,1,0,19,9.7V9.5A9.6,9.6,0,0,0,9.5,0Z"
                                          transform="translate(0.2 0)" fill={fill}/>
                                    {tickSvgPath}
                                </g>

                            </g>
                        );
                        circlePointsClassName.push("not-started");
                    }
                    else if (currJourneyElement && currJourneyElement.itemType === 2) {
                        var instyle1 = {
                            transform: "translate({0},{1})".format((cx - 13 - sub) + "px", (cy - 16) + "px")  //13,16 - values to be reduced from x and y, inorder toplace the circle in the path
                        };
                        var instyle2 = {
                            transform: "scale(1.5,1.5)"
                        };
                        circlePoints.push(
                            <g style={instyle1} key={i}>
                                <g style={instyle2}>
                                    <path d="M9.5,0A9.6,9.6,0,1,0,19,9.7V9.5A9.6,9.6,0,0,0,9.5,0Z"
                                          transform="translate(0.2 0)" fill={"#C2C2C6"}/>
                                    {tickSvgPath}
                                </g>

                            </g>
                        );
                        circlePointsClassName.push("plane");
                    }
                    else if (currJourneyElement) {
                        if (currJourneyElement.isCompleted()) {
                            var xPosition = cx - sub - 15;
                            if (Skilltron.app.AppHelper.isRtl()) {
                                xPosition += 29; // Since we are flipping, adding back icon's width
                            }
                            var instyle1 = {
                                transform: "translate({0},{1}) {2}".format((xPosition) + "px", cy - 15 + "px", Skilltron.app.AppHelper.isRtl() ? "scaleX(-1)" : "")
                            };
                            var instyle2 = {
                                transform: "scale(1.5,1.5)"
                            };
                            circlePoints.push(
                                <g style={instyle1} key={i}>
                                    <g style={instyle2}>
                                        <path d="M9.5,0A9.6,9.6,0,1,0,19,9.7V9.5A9.6,9.6,0,0,0,9.5,0Z"
                                              transform="translate(0.2 0)" fill={"#00b37d"}/>
                                        {tickSvgPath}
                                    </g>

                                </g>
                            );
                            circlePointsClassName.push("completed");
                            // <circle cx={cx} cy={cy} r={"15"} className={"completed"} strokeWidth="2"></circle>
                        } else {
                            var instyle1 = {
                                transform: "translate({0},{1})".format((cx - 13 - sub) + "px", (cy - 16) + "px")  //13,16 - values to be reduced from x and y, inorder toplace the circle in the path
                            };
                            var instyle2 = {
                                transform: "scale(1.5,1.5)"
                            };
                            var cls = "not-started";
                            var fill = "#c92434";
                            if (currJourneyElement.isInProgress() && currJourneyElement.currUserCompletion !== 1) {
                                cls = "in-progress";
                                fill = "#FF714E";
                            } else if (currJourneyElement.isAssigned && currJourneyElement.currUserCompletion === 1) {
                                cls = "in-progress";
                                fill = "#FF714E";
                            } else if (!currJourneyElement.isAssigned) {
                                cls = "not-started";
                            }
                            // circlePoints.push(<circle cx={cx} cy={cy} r={"10"} key={i} className={cls}
                            //                           strokeWidth="2"/>);
                            circlePoints.push(<g style={instyle1} key={i}>
                                <g style={instyle2}>
                                    <path d="M9.5,0A9.6,9.6,0,1,0,19,9.7V9.5A9.6,9.6,0,0,0,9.5,0Z"
                                          transform="translate(0.2 0)" fill={fill}/>
                                    {tickSvgPath}
                                </g>
                            </g>);
                            circlePointsClassName.push(cls);
                        }
                        /*                    if(firstCheckPoint === j) {
                                                flagPonts.firstPointY = cy + 270;
                                            } else if(halfwayPoint === j) {
                                                flagPonts.secondPointY = cy + 270;
                                            }*/
                    }
                    j++;
                }

                pathDirections.push({
                    x: cx,
                    y: cy
                });
            }
            var curveParams = {
                pathDirections: pathDirections,
                circlePoints: circlePoints,
                curveWidth: curveWidth
            };
            this.setState({
                curveParams: curveParams,
                circlePointsClassName: circlePointsClassName
            }, this.getMovingPoint)
        }
    },

    getMovingPoint: function () { //get the point where auto-scroll should happen
        var point = 0;
        var flag = true;
        var duration = 0;
        var itemsToShow = this.getStandardItemsToShow();
        itemsToShow.forEach(function (item, i) {
            if (item.elementType === 1) {
                point = this.state.curveParams.pathDirections[i * 2].x;
                duration++;
            }
            else if (item.itemType === 2) {
                point = this.state.curveParams.pathDirections[i * 2].x;
                duration++;
            }
            else {
                if (flag && !item.isCompleted()) {
                    point = this.state.curveParams.pathDirections[i * 2].x;
                    flag = false;
                    duration++;
                } else if (flag) {
                    point = this.state.curveParams.pathDirections[i * 2].x;
                    duration++;
                }
            }
        }, this);
        this.moveToPoint(duration, point);
    },

    render: function () {
        if (this.state.curveParams.pathDirections) {
            var items = [];
            var curvePath = "M20,130"; // starting point of curve
            var isRigidJourney = this.props.journeyData.isRigidJourney();
            var lastPointOfCyclist = 0;
            var flag = true;
            var itemsToShow = this.getStandardItemsToShow();
            itemsToShow.forEach(function (item, i) {
                var itemAnimateDirection = this.state.curveParams.pathDirections[i * 2].x - 105; //absolute positioning of module items near the path points
                var inStyle = {
                    left: Skilltron.app.AppHelper.isRtl() ? "auto" : itemAnimateDirection,
                    top: this.state.curveParams.pathDirections[i * 2].y + 58,
                    right: Skilltron.app.AppHelper.isRtl() ? itemAnimateDirection : "auto"
                };
                if ((item.elementType && item.elementType === 1) && this.props.journeyData.canRenderSurvey()) {
                    if (flag) {
                        flag = false;
                        lastPointOfCyclist++;
                    }
                    items.push(
                        <div key={items.length * new Date().valueOf()}
                             className={"corp-new-journey-item survey-item standard-journey-ctr {0}".format(this.props.isViewAllScreen ? "card-mini-view" : "")}
                             style={inStyle}>
                            <div
                                className={"header post-journey-text"}>{S.getLocaleText("skillDetailedView.journey.postjourneyheading")}</div>
                            {this.renderTakeSurveyBtn()}
                        </div>);
                } else if (item.itemType === 2) {
                    if (flag) {
                        lastPointOfCyclist++;
                        flag = false;
                    }
                    if (this.props.isViewAllScreen) {
                        inStyle.top = 120;
                    }
                    else {
                        this.state.curveParams.pathDirections[i * 2].y + 98
                    }
                    items.push(
                        <div className={"more-modules-count standard-journey"} style={inStyle} key={"more-modules-{0}".format(i)} onClick={this.getExpandedView.bind(null, true)}>
                            <div className={"mod-1"}/>
                            <div className={"mod-2"}/>
                            <div className={"mod-3"}>{S.getLocaleText("skillDetailedView.journey.moreLearning").format(item.count)}</div>
                        </div>);
                }
                else {
                    if (flag && item.isCompleted()) {
                        lastPointOfCyclist++;
                    } else if (flag) {
                        lastPointOfCyclist++;
                        flag = false;
                    }

                    var isLocked = false;
                    if (isRigidJourney && i > 0) {
                        var previousModule = this.props.journeyData.journeyElements[i - 1];
                        if (previousModule) {
                            isLocked = !previousModule.isCompleted();
                        }
                    }

                    items.push(
                        <SkilltronUI.view.corporate.developmentjourney.JourneyModuleCard
                            key={item.moduleId}
                            module={item} onClickModule={this.onClickModule.bind(null, item)}
                            isStandardJourney={true}
                            isViewAllScreen={this.props.isViewAllScreen}
                            isLocked={isLocked}
                            inStyle={inStyle}
                            user={this.props.user}
                            />
                    );
                }
            }, this);

            var cyclePath = "";
            var duration = lastPointOfCyclist;
            var j = 0;
            var renderCurvePath = "";
            if (!this.props.isViewAllScreen) {
                this.state.curveParams.pathDirections.forEach(function (item, i) {
                    if (i < this.state.curveParams.pathDirections.length - 1) {
                        if (i == 0) {
                            curvePath = curvePath + " S{0},{1}".format(item.x, item.y);
                        }
                        curvePath = curvePath + " {0},{1}".format(item.x, item.y);
                        if (i % 2 == 0) {
                            j++;
                        }
                        if (lastPointOfCyclist >= j) {
                            cyclePath = curvePath;
                        }
                    }
                }, this);
                if (this.props.journeyData.currentUserCompletion === 100) {
                    cyclePath = cyclePath + " L{0},{1}".format(this.state.curveParams.pathDirections[this.state.curveParams.pathDirections.length - 2].x + 130, (this.state.curveParams.pathDirections[this.state.curveParams.pathDirections.length - 2].y + 10));
                    curvePath = cyclePath;
                }
                renderCurvePath = (
                    <svg key={1} width={this.state.curveParams.curveWidth} height={"350"} className="chart">
                        <g>
                            <path d={curvePath} className={"curve-path"} fill="none" fillOpacity="1" strokeWidth="2"
                                  strokeDasharray="5"/>
                            <path d={cyclePath} className={"curve-path"} fill="none" fillOpacity="1" strokeWidth="2"
                                  id={"theMotionPath"} strokeDasharray="5"/>
                            {this.getStartingFlag()}
                            {this.state.curveParams.circlePoints}
                            {this.getCyclist(duration)}
                        </g>
                    </svg>);
            }
            else {
                // creating straight points for view all screen
                var path = [];
                var moduleStatus = [];
                var startPoint = 20;
                var nextPoint = 70;
                path.push(<path d={"M{0} 50 {1} 50".format(startPoint, nextPoint)} className={"curve-path"} fill="none" fillOpacity="1" strokeWidth="2" strokeDasharray="0"/>);

                this.state.circlePointsClassName.forEach(function (className, i) {
                    startPoint = nextPoint;
                    nextPoint = startPoint + 260;           // 260 is card width
                    var inStyles = {
                        top: 68,
                        left: startPoint - 20
                    };
                    if (className === "not-started" || className === "plane") {
                        curvePath = "M{0} 50 {1} 50".format(startPoint, nextPoint);
                        path.push(<path d={curvePath} className={"curve-path"} fill="none" fillOpacity="1"
                                        strokeWidth="2" strokeDasharray="2"/>);
                        if (className !== "plane") {
                            moduleStatus.push(<div style={inStyles} className="module-status not-started">{S.getLocaleText("skillDetailedView.journey.notStarted")}</div>);
                        }
                    } else if (className === "in-progress") {
                        var curvePath1 = "M{0} 50 {1} 50".format(startPoint, nextPoint - 130);
                        var curvePath2 = "M{0} 50 {1} 50".format(nextPoint - 130, nextPoint);
                        path.push(<path d={curvePath1} className={"curve-path"} fill="none" fillOpacity="1" strokeWidth="2" strokeDasharray="0"/>);
                        path.push(<path d={curvePath2} className={"curve-path"} fill="none" fillOpacity="1" strokeWidth="2" strokeDasharray="2"/>);
                        moduleStatus.push(<div style={inStyles} className="module-status in-progress">{S.getLocaleText("skillDetailedView.journey.inProgress")}</div>);
                    }
                    else {
                        curvePath = "M{0} 50 {1} 50".format(startPoint, nextPoint);
                        path.push(<path d={curvePath} className={"curve-path"} fill="none" fillOpacity="1" strokeWidth="2" strokeDasharray="0"/>);
                        moduleStatus.push(<div style={inStyles} className="module-status completed">{S.getLocaleText("skillDetailedView.journey.completed")}</div>);
                    }
                }, this);

                renderCurvePath = (
                    <svg key={1} width={this.state.curveParams.curveWidth} height={"300"} className="chart">
                        <g>
                            {path}
                            {this.state.curveParams.circlePoints}
                        </g>
                    </svg>
                );
            }

            var journeyInfoText = this.getJourneyInfo();

            var journeyDurationInfoText = "";
            var journeyDuration = this.props.journeyData.durationDays || 0;
            if (journeyDuration) {
                journeyDurationInfoText = <div className={"journey-duration-info"}>
                    {"( "}
                    {S.getLocaleText("skillDetailedView.journey.journeyDurationInfo")}
                    {" : "}
                    {Date.formatToHumanizedText(journeyDuration * 60 * 60 * 24)}
                    {")"}
                </div>;
            }

            return (
                <div className={"new-Listing-ctr {0}".format(this.props.isViewAllScreen ? "mini-view" : "")}>
                    <div className={"journey-info-container"}>
                        <div className={"journey-info"}>{journeyInfoText}</div>
                        {journeyDurationInfoText}
                    </div>
                    {renderCurvePath}
                    {moduleStatus}
                    {this.getJourneyTooltip()}
                    {items}
                    {this.props.journeyData.currentUserCompletion === 100 ? this.getCompletionTrophy() : ""}
                    {this.renderAssignPopConfirmation()}
                    {this.renderTypeFormEmbedWidget()}
                </div>);
        } else {
            return null;
        }
    },

    getStandardItemsToShow: function (isExpanded) {
        var isExpanded = isExpanded || this.props.isExpandedView;
        var journeyElements = this.props.journeyData.journeyElements;
        var items = [];
        var me = this;
        var element = this.props.isViewAllScreen ? $("#all-corp-journey") : $("#corp-journey-curve");
        var containrWidth = element.width();
        var itemsInScreen = Math.floor(containrWidth / 260); //260 is the gap between two points
        var surveyItem = null, countToShow = 0;

        if (!isExpanded && journeyElements.length > itemsInScreen) {
            if (itemsInScreen > 0) {
                for (var i = 0; i < itemsInScreen - 1; i++) {
                    items.push(journeyElements[i]);
                }
                journeyElements.forEach(function (item) {
                    if ((item.elementType && item.elementType === 1) && me.props.journeyData.canRenderSurvey()) {
                        surveyItem = item;
                    }
                });
                countToShow = journeyElements.length - (itemsInScreen - 1) - (surveyItem && 1);
                items.push({
                    itemType: 2,
                    count: countToShow
                });
                if (surveyItem) {
                    items.push(surveyItem);
                }
            }
        } else {
            items = items.concat(journeyElements);
        }
        return items;
    },

    getJourneyTooltip: function () {
        var isStarted = this.props.journeyData.currentUserCompletion > 0;
        if (!isStarted) {
            return (
                <div className={"journey-status-view"}>
                    <div className={"journey-status"}>{S.getLocaleText("skillDetailedView.journey.journeyStart")}</div>
                </div>);
        } else {
            // var learnerHoursCompletedSecs = 0;
            // this.props.journeyData.journeyElements.forEach(function(item){
            //     learnerHoursCompletedSecs += item.currUserTimeSpent * 60 || 0;
            // });
            var msg = this.props.journeyData.currentUserCompletion === 0 ? S.getLocaleText("skillDetailedView.journey.finishModuleMsg") : S.getLocaleText("skillDetailedView.journey.comppletedPercent").format(this.props.journeyData.currentUserCompletion);
            return (
                <div className={"journey-status-view"}>
                    <div className={"journey-status"}>
                        {msg}
                    </div>
                    {/* {learnerHoursCompletedSecs === 0 || this.props.journeyData.currentUserCompletion === 0 ? "" :
                        <div className={"journey-status"}>
                            {Date.formatToHumanizedText(learnerHoursCompletedSecs)}{S.getLocaleText("skillDetailedView.journey.ofLearning")}
                        </div>
                    } */}
                </div>);
        }
    },

    getCyclist: function (duration) {
        return this.props.journeyData.getCycleForJourney(duration).svg
    },

    getStartingFlag: function () {
        return (
            <g id={"flag"} key={new Date().valueOf()} transform={"scale(0.2,0.2) translate(60,420)"}>
                <path d="M45.8,244.7c4.9,0,8.9-.9,8.9-1.9s-4-1.9-8.9-1.9-9,.9-9,1.9S40.8,244.7,45.8,244.7Z"
                      transform="translate(-14.6 -14.3)" fill="#888" fillRule="evenodd"/>
                <path d="M35.7,252c11.7,0,21.1-4.5,21.1-10s-9.4-10-21.1-10-21.1,4.5-21.1,10S24.1,252,35.7,252Z"
                      transform="translate(-14.6 -14.3)" fill="#3e3639" fillRule="evenodd"/>
                <polygon
                    points="15.9 23.7 32.2 23.7 32.2 228.9 32.2 231.5 32.1 231.6 32.1 231.6 32 231.7 32 231.7 31.9 231.8 31.9 231.8 31.9 231.8 31.8 231.9 31.6 232 31.5 232.1 31.5 232.1 31.4 232.2 31.3 232.2 31.3 232.2 31.2 232.3 31.1 232.3 31 232.4 31 232.4 30.9 232.4 30.8 232.5 30.8 232.5 30.7 232.6 30.7 232.6 30.6 232.6 30.5 232.7 30.4 232.7 30.3 232.8 30.3 232.8 30.2 232.8 30.1 232.8 30.1 232.9 29.9 232.9 29.9 232.9 29.8 233 29.8 233 29.7 233 29.6 233.1 29.5 233.1 29.4 233.1 29.4 233.2 29.3 233.2 29.2 233.2 29.1 233.2 29 233.3 28.9 233.3 28.8 233.3 28.7 233.4 28.7 233.4 28.5 233.4 28.5 233.4 28.4 233.5 28.3 233.5 28.2 233.5 28.1 233.6 28.1 233.6 27.9 233.6 27.9 233.6 27.8 233.6 27.6 233.7 27.6 233.7 27.4 233.7 27.4 233.7 27.3 233.8 27.2 233.8 27.1 233.8 26.9 233.8 26.9 233.8 26.8 233.9 26.7 233.9 26.6 233.9 26.5 233.9 26.4 233.9 26.3 234 26.2 234 26.1 234 26 234 25.9 234 25.8 234 25.7 234 25.6 234.1 25.5 234.1 25.4 234.1 25.2 234.1 25.2 234.1 25 234.1 24.9 234.1 24.9 234.1 24.7 234.1 24.7 234.1 24.5 234.2 24.4 234.2 24.3 234.2 24.2 234.2 24.1 234.2 23.9 234.2 23.9 234.2 23.6 234.2 23.6 234.2 23.4 234.2 23.4 234.2 23.2 234.2 23.1 234.2 23 234.2 22.8 234.2 22.7 234.2 22.6 234.2 22.5 234.2 22.4 234.2 22.3 234.2 22.3 234.2 22.2 234.2 22.1 234.2 22 234.2 22 234.2 21.8 234.2 21.7 234.2 21.7 234.2 21.6 234.2 21.5 234.2 21.5 234.2 21.4 234.2 21.2 234.2 21.2 234.2 21.1 234.2 21 234.1 20.9 234.1 20.9 234.1 20.8 234.1 20.7 234.1 20.7 234.1 20.5 234.1 20.4 234.1 20.4 234.1 20.3 234.1 20.2 234.1 20.1 234.1 20 234 19.9 234 19.9 234 19.7 234 19.7 234 19.6 234 19.5 234 19.4 234 19.4 234 19.3 233.9 19.2 233.9 19.2 233.9 19.1 233.9 19 233.9 18.9 233.9 18.9 233.9 18.8 233.8 18.7 233.8 18.6 233.8 18.5 233.8 18.4 233.8 18.3 233.8 18.2 233.7 18.1 233.7 18 233.7 18 233.7 17.9 233.7 17.8 233.6 17.8 233.6 17.7 233.6 17.6 233.6 17.5 233.6 17.4 233.5 17.3 233.5 17.3 233.5 17.2 233.5 17.1 233.4 17 233.4 16.9 233.4 16.5 233.3 16.5 233.2 16.5 233.2 16.4 233.2 16.3 233.2 16.2 233.1 16.1 233.1 16 233.1 15.9 233 15.9 228.8 15.9 23.7"
                    fill="#a37d73" fillRule="evenodd"/>
                <path d="M30.5,37.9H46.8v1.5a13.3,13.3,0,0,1-16.3,0Z" transform="translate(-14.6 -14.3)" fill="#170603"
                      fillRule="evenodd"/>
                <polygon
                    points="24.1 23.7 15.9 23.7 15.9 228.9 15.9 231.5 16 231.6 16 231.6 16.1 231.7 16.1 231.7 16.2 231.7 16.2 231.8 16.3 231.8 16.3 231.9 16.4 231.9 16.5 232 16.6 232.1 16.7 232.1 16.7 232.1 16.8 232.2 16.8 232.2 16.9 232.2 17 232.3 17 232.3 17.1 232.4 17.1 232.4 17.2 232.4 17.3 232.5 17.3 232.5 17.4 232.5 17.5 232.6 17.5 232.6 17.6 232.6 17.6 232.7 17.7 232.7 17.8 232.7 17.8 232.8 17.9 232.8 18 232.8 18 232.8 18.1 232.9 18.2 232.9 18.3 233 18.4 233 18.4 233 18.5 233.1 18.6 233.1 18.6 233.1 18.7 233.1 18.8 233.2 18.9 233.2 19 233.2 19 233.2 19.1 233.3 19.2 233.3 19.3 233.3 19.4 233.4 19.4 233.4 19.5 233.4 19.6 233.4 19.7 233.4 19.8 233.5 19.8 233.5 19.9 233.5 20 233.6 20.1 233.6 20.2 233.6 20.3 233.6 20.4 233.6 20.5 233.7 20.5 233.7 20.6 233.7 20.7 233.7 20.8 233.7 20.9 233.8 21 233.8 21.1 233.8 21.2 233.8 21.2 233.8 21.4 233.9 21.4 233.9 21.5 233.9 21.7 233.9 21.8 233.9 21.9 234 22 234 22.1 234 22.2 234 22.3 234 22.4 234 22.4 234 22.6 234.1 22.8 234.1 22.9 234.1 22.9 234.1 23.1 234.1 23.2 234.1 23.4 234.1 23.4 234.1 23.6 234.2 23.7 234.2 23.7 234.2 23.9 234.2 24 234.2 24.1 234.2 24.1 228.9 24.1 23.7"
                    fill="#bd9585" fillRule="evenodd"/>
                <path d="M38.7,37.9H30.5v1.5a13.7,13.7,0,0,0,8.2,2.8Z" transform="translate(-14.6 -14.3)" fill="#53362b"
                      fillRule="evenodd"/>
                <path d="M38.7,14.3A13.3,13.3,0,1,1,25.3,27.6,13.3,13.3,0,0,1,38.7,14.3Z"
                      transform="translate(-14.6 -14.3)" fill="#a37d73" fillRule="evenodd"/>
                <path d="M32,39.1a13.3,13.3,0,1,1,13.3-23Z" transform="translate(-14.6 -14.3)" fill="#bd9585"
                      fillRule="evenodd"/>
                <path d="M52,27.6a13.4,13.4,0,0,1-26.7,0c0,9.5,12.2,10.3,13.3,10.3C43.1,37.9,52,36.2,52,27.6Z"
                      transform="translate(-14.6 -14.3)" fill="#53362b" fillRule="evenodd"/>
                <path d="M25.3,27.6A13.4,13.4,0,0,0,38.7,40.9v-3C34.2,37.9,25.3,35.2,25.3,27.6Z"
                      transform="translate(-14.6 -14.3)" fill="#6f3e31" fillRule="evenodd"/>
                <path
                    d="M30.5,40.9A19.2,19.2,0,0,0,38.7,43a14.7,14.7,0,0,0,8.1-2.1h92.7L127.2,79.8l12.3,38.8H46.8a18.1,18.1,0,0,1-8.1,2.1,20.3,20.3,0,0,1-8.2-2.1Z"
                    transform="translate(-14.6 -14.3)" fill="#009844" fillRule="evenodd"/>
                <path d="M38.7,43h0a14.7,14.7,0,0,0,8.1-2.1v77.7h0a18.1,18.1,0,0,1-8.1,2.1Z"
                      transform="translate(-14.6 -14.3)" fill="#007a3c" fillRule="evenodd"/>
                <polygon points="96.5 26.6 124.9 26.6 112.6 65.5 124.9 104.4 59.9 104.4 96.5 26.6" fill="#007a3c"
                         fillRule="evenodd"/>
            </g>
        )
    },
    /*

        getCheckPointFlag: function () {
            return(
                <g>
                    <g id={"flag1"} transform={"scale(0.25,0.25) translate({0},{1})".format(this.state.curveParams.flagPonts.firstPointX,this.state.curveParams.flagPonts.firstPointY)}>
                        <path d="M45.8,244.7c4.9,0,8.9-.9,8.9-1.9s-4-1.9-8.9-1.9-9,.9-9,1.9S40.8,244.7,45.8,244.7Z" transform="translate(-14.6 -14.3)" fill="#888"fillRule = "evenodd"/>
                        <path d="M35.7,252c11.7,0,21.1-4.5,21.1-10s-9.4-10-21.1-10-21.1,4.5-21.1,10S24.1,252,35.7,252Z" transform="translate(-14.6 -14.3)" fill="#3e3639"fillRule = "evenodd"/>
                        <polygon points="15.9 23.7 32.2 23.7 32.2 228.9 32.2 231.5 32.1 231.6 32.1 231.6 32 231.7 32 231.7 31.9 231.8 31.9 231.8 31.9 231.8 31.8 231.9 31.6 232 31.5 232.1 31.5 232.1 31.4 232.2 31.3 232.2 31.3 232.2 31.2 232.3 31.1 232.3 31 232.4 31 232.4 30.9 232.4 30.8 232.5 30.8 232.5 30.7 232.6 30.7 232.6 30.6 232.6 30.5 232.7 30.4 232.7 30.3 232.8 30.3 232.8 30.2 232.8 30.1 232.8 30.1 232.9 29.9 232.9 29.9 232.9 29.8 233 29.8 233 29.7 233 29.6 233.1 29.5 233.1 29.4 233.1 29.4 233.2 29.3 233.2 29.2 233.2 29.1 233.2 29 233.3 28.9 233.3 28.8 233.3 28.7 233.4 28.7 233.4 28.5 233.4 28.5 233.4 28.4 233.5 28.3 233.5 28.2 233.5 28.1 233.6 28.1 233.6 27.9 233.6 27.9 233.6 27.8 233.6 27.6 233.7 27.6 233.7 27.4 233.7 27.4 233.7 27.3 233.8 27.2 233.8 27.1 233.8 26.9 233.8 26.9 233.8 26.8 233.9 26.7 233.9 26.6 233.9 26.5 233.9 26.4 233.9 26.3 234 26.2 234 26.1 234 26 234 25.9 234 25.8 234 25.7 234 25.6 234.1 25.5 234.1 25.4 234.1 25.2 234.1 25.2 234.1 25 234.1 24.9 234.1 24.9 234.1 24.7 234.1 24.7 234.1 24.5 234.2 24.4 234.2 24.3 234.2 24.2 234.2 24.1 234.2 23.9 234.2 23.9 234.2 23.6 234.2 23.6 234.2 23.4 234.2 23.4 234.2 23.2 234.2 23.1 234.2 23 234.2 22.8 234.2 22.7 234.2 22.6 234.2 22.5 234.2 22.4 234.2 22.3 234.2 22.3 234.2 22.2 234.2 22.1 234.2 22 234.2 22 234.2 21.8 234.2 21.7 234.2 21.7 234.2 21.6 234.2 21.5 234.2 21.5 234.2 21.4 234.2 21.2 234.2 21.2 234.2 21.1 234.2 21 234.1 20.9 234.1 20.9 234.1 20.8 234.1 20.7 234.1 20.7 234.1 20.5 234.1 20.4 234.1 20.4 234.1 20.3 234.1 20.2 234.1 20.1 234.1 20 234 19.9 234 19.9 234 19.7 234 19.7 234 19.6 234 19.5 234 19.4 234 19.4 234 19.3 233.9 19.2 233.9 19.2 233.9 19.1 233.9 19 233.9 18.9 233.9 18.9 233.9 18.8 233.8 18.7 233.8 18.6 233.8 18.5 233.8 18.4 233.8 18.3 233.8 18.2 233.7 18.1 233.7 18 233.7 18 233.7 17.9 233.7 17.8 233.6 17.8 233.6 17.7 233.6 17.6 233.6 17.5 233.6 17.4 233.5 17.3 233.5 17.3 233.5 17.2 233.5 17.1 233.4 17 233.4 16.9 233.4 16.5 233.3 16.5 233.2 16.5 233.2 16.4 233.2 16.3 233.2 16.2 233.1 16.1 233.1 16 233.1 15.9 233 15.9 228.8 15.9 23.7" fill="#a37d73"fillRule = "evenodd"/>
                        <path d="M30.5,37.9H46.8v1.5a13.3,13.3,0,0,1-16.3,0Z" transform="translate(-14.6 -14.3)" fill="#170603"fillRule = "evenodd"/>
                        <polygon points="24.1 23.7 15.9 23.7 15.9 228.9 15.9 231.5 16 231.6 16 231.6 16.1 231.7 16.1 231.7 16.2 231.7 16.2 231.8 16.3 231.8 16.3 231.9 16.4 231.9 16.5 232 16.6 232.1 16.7 232.1 16.7 232.1 16.8 232.2 16.8 232.2 16.9 232.2 17 232.3 17 232.3 17.1 232.4 17.1 232.4 17.2 232.4 17.3 232.5 17.3 232.5 17.4 232.5 17.5 232.6 17.5 232.6 17.6 232.6 17.6 232.7 17.7 232.7 17.8 232.7 17.8 232.8 17.9 232.8 18 232.8 18 232.8 18.1 232.9 18.2 232.9 18.3 233 18.4 233 18.4 233 18.5 233.1 18.6 233.1 18.6 233.1 18.7 233.1 18.8 233.2 18.9 233.2 19 233.2 19 233.2 19.1 233.3 19.2 233.3 19.3 233.3 19.4 233.4 19.4 233.4 19.5 233.4 19.6 233.4 19.7 233.4 19.8 233.5 19.8 233.5 19.9 233.5 20 233.6 20.1 233.6 20.2 233.6 20.3 233.6 20.4 233.6 20.5 233.7 20.5 233.7 20.6 233.7 20.7 233.7 20.8 233.7 20.9 233.8 21 233.8 21.1 233.8 21.2 233.8 21.2 233.8 21.4 233.9 21.4 233.9 21.5 233.9 21.7 233.9 21.8 233.9 21.9 234 22 234 22.1 234 22.2 234 22.3 234 22.4 234 22.4 234 22.6 234.1 22.8 234.1 22.9 234.1 22.9 234.1 23.1 234.1 23.2 234.1 23.4 234.1 23.4 234.1 23.6 234.2 23.7 234.2 23.7 234.2 23.9 234.2 24 234.2 24.1 234.2 24.1 228.9 24.1 23.7" fill="#bd9585"fillRule = "evenodd"/>
                        <path d="M38.7,37.9H30.5v1.5a13.7,13.7,0,0,0,8.2,2.8Z" transform="translate(-14.6 -14.3)" fill="#53362b"fillRule = "evenodd"/>
                        <path d="M38.7,14.3A13.3,13.3,0,1,1,25.3,27.6,13.3,13.3,0,0,1,38.7,14.3Z" transform="translate(-14.6 -14.3)" fill="#a37d73"fillRule = "evenodd"/>
                        <path d="M32,39.1a13.3,13.3,0,1,1,13.3-23Z" transform="translate(-14.6 -14.3)" fill="#bd9585"fillRule = "evenodd"/>
                        <path d="M52,27.6a13.4,13.4,0,0,1-26.7,0c0,9.5,12.2,10.3,13.3,10.3C43.1,37.9,52,36.2,52,27.6Z" transform="translate(-14.6 -14.3)" fill="#53362b"fillRule = "evenodd"/>
                        <path d="M25.3,27.6A13.4,13.4,0,0,0,38.7,40.9v-3C34.2,37.9,25.3,35.2,25.3,27.6Z" transform="translate(-14.6 -14.3)" fill="#6f3e31"fillRule = "evenodd"/>
                        <path d="M30.5,40.9A19.2,19.2,0,0,0,38.7,43a14.7,14.7,0,0,0,8.1-2.1h92.7L127.2,79.8l12.3,38.8H46.8a18.1,18.1,0,0,1-8.1,2.1,20.3,20.3,0,0,1-8.2-2.1Z" transform="translate(-14.6 -14.3)" fill="#ee6723" fillRule = "evenodd"/>
                        <path d="M38.7,43h0a14.7,14.7,0,0,0,8.1-2.1v77.7h0a18.1,18.1,0,0,1-8.1,2.1Z" transform="translate(-14.6 -14.3)" fill="#ee6723"fillRule = "evenodd"/>
                        <polygon points="96.5 26.6 124.9 26.6 112.6 65.5 124.9 104.4 59.9 104.4 96.5 26.6" fill="#ee6723" fillRule = "evenodd"/>
                        <text x="35" y="80" fontFamily="SFUIText-Bold" fontSize="33" fill="white">20%</text>
                    </g>
                    <g id={"flag2"} transform={"scale(0.25,0.25) translate({0},{1})".format(this.state.curveParams.flagPonts.secondPointX,this.state.curveParams.flagPonts.secondPointY)}>
                        <path d="M45.8,244.7c4.9,0,8.9-.9,8.9-1.9s-4-1.9-8.9-1.9-9,.9-9,1.9S40.8,244.7,45.8,244.7Z" transform="translate(-14.6 -14.3)" fill="#888"fillRule = "evenodd"/>
                        <path d="M35.7,252c11.7,0,21.1-4.5,21.1-10s-9.4-10-21.1-10-21.1,4.5-21.1,10S24.1,252,35.7,252Z" transform="translate(-14.6 -14.3)" fill="#3e3639"fillRule = "evenodd"/>
                        <polygon points="15.9 23.7 32.2 23.7 32.2 228.9 32.2 231.5 32.1 231.6 32.1 231.6 32 231.7 32 231.7 31.9 231.8 31.9 231.8 31.9 231.8 31.8 231.9 31.6 232 31.5 232.1 31.5 232.1 31.4 232.2 31.3 232.2 31.3 232.2 31.2 232.3 31.1 232.3 31 232.4 31 232.4 30.9 232.4 30.8 232.5 30.8 232.5 30.7 232.6 30.7 232.6 30.6 232.6 30.5 232.7 30.4 232.7 30.3 232.8 30.3 232.8 30.2 232.8 30.1 232.8 30.1 232.9 29.9 232.9 29.9 232.9 29.8 233 29.8 233 29.7 233 29.6 233.1 29.5 233.1 29.4 233.1 29.4 233.2 29.3 233.2 29.2 233.2 29.1 233.2 29 233.3 28.9 233.3 28.8 233.3 28.7 233.4 28.7 233.4 28.5 233.4 28.5 233.4 28.4 233.5 28.3 233.5 28.2 233.5 28.1 233.6 28.1 233.6 27.9 233.6 27.9 233.6 27.8 233.6 27.6 233.7 27.6 233.7 27.4 233.7 27.4 233.7 27.3 233.8 27.2 233.8 27.1 233.8 26.9 233.8 26.9 233.8 26.8 233.9 26.7 233.9 26.6 233.9 26.5 233.9 26.4 233.9 26.3 234 26.2 234 26.1 234 26 234 25.9 234 25.8 234 25.7 234 25.6 234.1 25.5 234.1 25.4 234.1 25.2 234.1 25.2 234.1 25 234.1 24.9 234.1 24.9 234.1 24.7 234.1 24.7 234.1 24.5 234.2 24.4 234.2 24.3 234.2 24.2 234.2 24.1 234.2 23.9 234.2 23.9 234.2 23.6 234.2 23.6 234.2 23.4 234.2 23.4 234.2 23.2 234.2 23.1 234.2 23 234.2 22.8 234.2 22.7 234.2 22.6 234.2 22.5 234.2 22.4 234.2 22.3 234.2 22.3 234.2 22.2 234.2 22.1 234.2 22 234.2 22 234.2 21.8 234.2 21.7 234.2 21.7 234.2 21.6 234.2 21.5 234.2 21.5 234.2 21.4 234.2 21.2 234.2 21.2 234.2 21.1 234.2 21 234.1 20.9 234.1 20.9 234.1 20.8 234.1 20.7 234.1 20.7 234.1 20.5 234.1 20.4 234.1 20.4 234.1 20.3 234.1 20.2 234.1 20.1 234.1 20 234 19.9 234 19.9 234 19.7 234 19.7 234 19.6 234 19.5 234 19.4 234 19.4 234 19.3 233.9 19.2 233.9 19.2 233.9 19.1 233.9 19 233.9 18.9 233.9 18.9 233.9 18.8 233.8 18.7 233.8 18.6 233.8 18.5 233.8 18.4 233.8 18.3 233.8 18.2 233.7 18.1 233.7 18 233.7 18 233.7 17.9 233.7 17.8 233.6 17.8 233.6 17.7 233.6 17.6 233.6 17.5 233.6 17.4 233.5 17.3 233.5 17.3 233.5 17.2 233.5 17.1 233.4 17 233.4 16.9 233.4 16.5 233.3 16.5 233.2 16.5 233.2 16.4 233.2 16.3 233.2 16.2 233.1 16.1 233.1 16 233.1 15.9 233 15.9 228.8 15.9 23.7" fill="#a37d73"fillRule = "evenodd"/>
                        <path d="M30.5,37.9H46.8v1.5a13.3,13.3,0,0,1-16.3,0Z" transform="translate(-14.6 -14.3)" fill="#170603"fillRule = "evenodd"/>
                        <polygon points="24.1 23.7 15.9 23.7 15.9 228.9 15.9 231.5 16 231.6 16 231.6 16.1 231.7 16.1 231.7 16.2 231.7 16.2 231.8 16.3 231.8 16.3 231.9 16.4 231.9 16.5 232 16.6 232.1 16.7 232.1 16.7 232.1 16.8 232.2 16.8 232.2 16.9 232.2 17 232.3 17 232.3 17.1 232.4 17.1 232.4 17.2 232.4 17.3 232.5 17.3 232.5 17.4 232.5 17.5 232.6 17.5 232.6 17.6 232.6 17.6 232.7 17.7 232.7 17.8 232.7 17.8 232.8 17.9 232.8 18 232.8 18 232.8 18.1 232.9 18.2 232.9 18.3 233 18.4 233 18.4 233 18.5 233.1 18.6 233.1 18.6 233.1 18.7 233.1 18.8 233.2 18.9 233.2 19 233.2 19 233.2 19.1 233.3 19.2 233.3 19.3 233.3 19.4 233.4 19.4 233.4 19.5 233.4 19.6 233.4 19.7 233.4 19.8 233.5 19.8 233.5 19.9 233.5 20 233.6 20.1 233.6 20.2 233.6 20.3 233.6 20.4 233.6 20.5 233.7 20.5 233.7 20.6 233.7 20.7 233.7 20.8 233.7 20.9 233.8 21 233.8 21.1 233.8 21.2 233.8 21.2 233.8 21.4 233.9 21.4 233.9 21.5 233.9 21.7 233.9 21.8 233.9 21.9 234 22 234 22.1 234 22.2 234 22.3 234 22.4 234 22.4 234 22.6 234.1 22.8 234.1 22.9 234.1 22.9 234.1 23.1 234.1 23.2 234.1 23.4 234.1 23.4 234.1 23.6 234.2 23.7 234.2 23.7 234.2 23.9 234.2 24 234.2 24.1 234.2 24.1 228.9 24.1 23.7" fill="#bd9585"fillRule = "evenodd"/>
                        <path d="M38.7,37.9H30.5v1.5a13.7,13.7,0,0,0,8.2,2.8Z" transform="translate(-14.6 -14.3)" fill="#53362b"fillRule = "evenodd"/>
                        <path d="M38.7,14.3A13.3,13.3,0,1,1,25.3,27.6,13.3,13.3,0,0,1,38.7,14.3Z" transform="translate(-14.6 -14.3)" fill="#a37d73"fillRule = "evenodd"/>
                        <path d="M32,39.1a13.3,13.3,0,1,1,13.3-23Z" transform="translate(-14.6 -14.3)" fill="#bd9585"fillRule = "evenodd"/>
                        <path d="M52,27.6a13.4,13.4,0,0,1-26.7,0c0,9.5,12.2,10.3,13.3,10.3C43.1,37.9,52,36.2,52,27.6Z" transform="translate(-14.6 -14.3)" fill="#53362b"fillRule = "evenodd"/>
                        <path d="M25.3,27.6A13.4,13.4,0,0,0,38.7,40.9v-3C34.2,37.9,25.3,35.2,25.3,27.6Z" transform="translate(-14.6 -14.3)" fill="#6f3e31"fillRule = "evenodd"/>
                        <path d="M30.5,40.9A19.2,19.2,0,0,0,38.7,43a14.7,14.7,0,0,0,8.1-2.1h92.7L127.2,79.8l12.3,38.8H46.8a18.1,18.1,0,0,1-8.1,2.1,20.3,20.3,0,0,1-8.2-2.1Z" transform="translate(-14.6 -14.3)" fill="#ee6723" fillRule = "evenodd"/>
                        <path d="M38.7,43h0a14.7,14.7,0,0,0,8.1-2.1v77.7h0a18.1,18.1,0,0,1-8.1,2.1Z" transform="translate(-14.6 -14.3)" fill="#ee6723"fillRule = "evenodd"/>
                        <polygon points="96.5 26.6 124.9 26.6 112.6 65.5 124.9 104.4 59.9 104.4 96.5 26.6" fill="#ee6723" fillRule = "evenodd"/>
                        <text x="35" y="80" fontFamily="SFUIText-Bold" fontSize="33" fill="white">50%</text>
                    </g>
                </g>
            )
        },
    */

    isLockedForEnrollment: function (journeyElement) {
        return !journeyElement.isAssigned;
    },

    onClickModule: function (journeyElement) {
        if (journeyElement.isAssigned || journeyElement.isLiveModule()) {
            this.openModule(journeyElement);
        } else {
            this.setState({
                assignmentConfirmation: true,
                currentJourneyElement: journeyElement
            })
        }
    },

    getExpandedView: function () {
        this.getCurvePath(true);
        this.props.onExpansionChange(true);
    },

    renderAssignPopConfirmation: function () {
        var toRender = "";
        if (this.state.assignmentConfirmation) {
            var msg = S.getLocaleText("skillDetailedView.journey.assignmentconfirmation")
            if (this.state.currentJourneyElement.isClassRoomModule()) {
                msg = S.getLocaleText("skillDetailedView.journey.selectBatchConfirmation")
            }
            toRender = (
                <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                    <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"assignment-confirmation"}
                                                                     messageText={msg}
                                                                     displayNoButton={true}
                                                                     onCancel={this.hideAssignConfirmation}
                                                                     onSubmit={this.assignModule.bind(null, this.state.currentJourneyElement)}/>
                </SkilltronUI.util.LocalizedOverlay>)
        }
        return toRender;
    },

    hideAssignConfirmation: function () {
        this.setState({
            assignmentConfirmation: false,
            currentJourneyElement: null
        })
    },

    assignModule: function (journeyElement) {
        this.setState({
            assignmentConfirmation: false,
            currentJourneyElement: null
        });

        if (journeyElement.isClassRoomModule()) {
            this.getModuleDetails(journeyElement.moduleId)
        } else {
            var publishConfig = {
                moduleId: journeyElement.moduleId,
                userIds: [this.props.user.userId],
                isJourneyMode: false,
                assignUserToSkillIfNotMapped: true,
                enrollmentType: this.props.journeyData.enrollmentType,
            };
            if (journeyElement.isLiveModule()) {
                publishConfig.logoIdentifier = LogoLoader.getLogoIdentifier();
            }
            Skilltron.app.AppHelper.showLoadingMask({
                text: S.getLocaleText("skillDetailedView.journey.assignmentloading")
            });
            var me = this;
            var moduleTypeInfo = this.getModuleTypeInfo();
            var publishModuleOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl(moduleTypeInfo.reporteeEnrollingUrl),
                parameterString: JSON.stringify(publishConfig),
                callback: function () {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    me.openModule(journeyElement);
                }
            });
            publishModuleOperation.submitRequest();
        }
    },


    openModule: function (journeyElement) {
        if (journeyElement.isMOOCMOdule()) {
            LearnerNavigationHelper.getMoocModuleUrlForJourney(journeyElement).then(({partnerRedirectUrl, isHostedModule})=>{
                journeyElement.partnerRedirectUrl = partnerRedirectUrl;
                journeyElement.checkAndSetProgressForMOOCModule(()=> this.props.onElementUpdate());
                if(isHostedModule){
                    Skilltron.app.AppHelper.navigateToUrl(partnerRedirectUrl);
                } else {
                    window.open(partnerRedirectUrl);
                }
            }).catch(error=> console.error(error));
        } else if (journeyElement.isLiveModule()) {
            this.renderModuleDetails(journeyElement);
        } else {
            Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(journeyElement.moduleId));
        }
    },

    renderModuleDetails: function (journeyModule) {
        var moduleToRenderInDetail = journeyModule;
        if (journeyModule.isAssigned) {
            moduleToRenderInDetail.isEnrolledAlready = true;
        }
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"module-detail-overlay"}>
                    <SkilltronUI.view.exploration.ModuleExplorationDetailedView moduleData={moduleToRenderInDetail}
                                                                                onEnrolled={this.onEnrolled}
                                                                                isJourneyMode={true}
                                                                                user={this.props.user}/>
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    onEnrolled: function (updatedModuleData) {
        var isEnrolled = updatedModuleData.isEnrolledAlready;
        if (isEnrolled) {
            updatedModuleData.isAssigned = true;
        }
    },

    getModuleTypeInfo: function () {
        return {
            reporteeEnrollingUrl: "api/module/pushModulesToLearner",
        };
    },

    getDetailByModuleType: function (type) {
        var types = Skilltron.model.skill.SkillModule.getModuleTypesAndNames(type)
        var typeName = "";
        types.forEach(function (item) {
            if (item.moduleType === type) {
                typeName = item.typeName
            }
        });
        return typeName;
    },

    moveToPoint: function (duration, x) {
        var element = $("#corp-journey-curve");
        x = x - 200;
        if (x < 0) {
            x = 0;
        }
        if (element && x > 0) {
            duration = (duration) * 800;
            $("#corp-journey-curve").children(":first").animate({
                scrollLeft: x
            }, duration, "linear");
        }
    },

    getCompletionTrophy: function () {
        var inStyleLeft = this.props.isViewAllScreen ? 120 : 100;
        var instyle = {
            left: "{0}px".format(this.state.curveParams.pathDirections[this.state.curveParams.pathDirections.length - 1].x + inStyleLeft),
            top: this.props.isViewAllScreen ? "100px" : "{0}px".format(this.state.curveParams.pathDirections[this.state.curveParams.pathDirections.length - 1].y + 30)
        };
        var cardHeightCls = this.canShowCertificateBtn() ? " with-download-btn" : "";
        return (
            <div className={"completed-status-ctr {0}".format(cardHeightCls)} style={instyle}>
                <div className={"trophy-ctr"}>
                    <img src={"Images/illustrations/CompletionBadge.svg"}/>
                </div>
                <div className={"message-ctr"}>
                    <div className={"header"}>{S.getLocaleText("skillDetailedView.journey.congratulations")}</div>
                    <div className={"content"}>{S.getLocaleText("skillDetailedView.journey.successCompletion")}</div>
                </div>
                {this.getDownloadCertificateButton()}
            </div>
        )
    },

    renderTakeSurveyBtn: function () {
        var takeSurveyBtn = "", isSurveyAvailable = false;
        if (this.props.journeyData.journeyMetaData) {
            var journeyMetaObject = JSON.parse(this.props.journeyData.journeyMetaData);
            isSurveyAvailable = journeyMetaObject.surveyId !== null && journeyMetaObject.surveyId !== "";
        }
        if (isSurveyAvailable && this.props.journeyData.journeyUserMetaData) {
            var journeyUserMetaObject = JSON.parse(this.props.journeyData.journeyUserMetaData);
            if (journeyUserMetaObject.webhookResponse === "" || journeyUserMetaObject.webhookResponse !== null) {
                takeSurveyBtn = <AppButton key={4} buttonCls="close-alert-button"
                                           buttonIconCls=""
                                           disabled={this.props.journeyData.currentUserCompletion !== 100}
                                           buttonLabel={S.getLocaleText("moduleDetailedView.listing.takeSurveyLabel")}
                                           clickHandler={this.showSurveyForm}/>;
            }
        } else if (isSurveyAvailable) {
            takeSurveyBtn = <AppButton key={4} buttonCls="close-alert-button"
                                       buttonIconCls=""
                                       disabled={this.props.journeyData.currentUserCompletion !== 100}
                                       buttonLabel={S.getLocaleText("moduleDetailedView.listing.takeSurveyLabel")}
                                       clickHandler={this.showSurveyForm}/>;
        }
        return takeSurveyBtn;
    },

    showSurveyForm: function () {
        var typeFormRef = this.refs.typeformEmbed;
        typeFormRef.typeform.open();
    },

    closeSurveyForm: function () {
        var typeFormRef = this.refs.typeformEmbed;
        if (typeFormRef) {
            typeFormRef.typeform.close();
            this.initiateJourneyRender();
        }
    },

    renderTypeFormEmbedWidget: function () {
        var toRender = "";
        if (this.props.journeyData.canRenderSurvey()) {
            toRender = <TypeformEmbed
                popup
                autoOpen={false}
                autoClose={1}
                url={this.props.journeyData.userSurveyUrl}
                hideHeaders
                hideFooter
                ref={"typeformEmbed"}
                style={{top: 100}}
                onSubmit={this.onTypeFormSubmit}
            />
        }
        return toRender;
    },

    onTypeFormSubmit: function () {
        var journeyUserMeta = {
            "webhookResponse": "submitted"
        };
        this.props.journeyData.setUserJourneyMetaData(JSON.stringify(journeyUserMeta));
        this.closeSurveyForm();
    },

    canRenderSurvey: function () {
        var isSurveyAvailable, canRenderSurvey = false;
        if (this.props.journeyData.journeyMetaData) {
            var journeyMetaObject = JSON.parse(this.props.journeyData.journeyMetaData);
            isSurveyAvailable = typeof journeyMetaObject.surveyId !== "undefined" && journeyMetaObject.surveyId !== null && journeyMetaObject.surveyId !== "";
        }
        if (isSurveyAvailable && this.props.journeyData.journeyUserMetaData) {
            var journeyUserMetaObject = JSON.parse(this.props.journeyData.journeyUserMetaData);
            canRenderSurvey = journeyUserMetaObject.webhookResponse === "" || journeyUserMetaObject.webhookResponse === null;
        } else if (isSurveyAvailable) {
            canRenderSurvey = true;
        }
        return canRenderSurvey;
    },


    canShowCertificateBtn: function () {
        var certificatePreference = this.props.user.getModuleCertificateConfiguration();
        var journeyCertificate = certificatePreference.find(function (certificate) {
            return certificate.moduleType === Skilltron.model.skill.SkillModule.CertificateContextTypes.JOURNEY;
        });
        var isTemplatesConfigured = journeyCertificate && journeyCertificate.preferredCertificateDesignIds.length > 0;
        return this.props.journeyData.isCertificateAvailable && isTemplatesConfigured;
    },

    getDownloadCertificateButton: function () {
        var downloadCertificateBtn = "";
        if (this.canShowCertificateBtn()) {
            downloadCertificateBtn = <AppButton key={5} buttonCls="close-alert-button"
                                                buttonIconCls="" buttonLabel={"common.downloadCertificate"}
                                                clickHandler={downloadCertificate.bind(this, Skilltron.model.UserCertificate.CertificateTypes.JOURNEY, this.props.journeyData.journeyId)}/>;
        }
        return downloadCertificateBtn;
    },

    /*
        getCheckPointCoordinates :  function () {
            var firstCheckPoint = this.props.journeyData.journeyElements.length * 0.2;
            var halfwayPoint = this.props.journeyData.journeyElements.length * 0.5;
            var flagPonts = {};
            if(firstCheckPoint >= 1) {
                flagPonts.firstPointX = Math.round(firstCheckPoint) > firstCheckPoint ? ((Math.round(firstCheckPoint) - 1)*1000 + 660) : ((Math.round(firstCheckPoint) - 1)*1000 + 520);
            } else {
                flagPonts.firstPointX = 550;
            }

            if(halfwayPoint >= 1) {
                flagPonts.secondPointX = Math.round(halfwayPoint) > halfwayPoint ? ((Math.round(halfwayPoint) - 1)*1000 + 660) : ((Math.round(halfwayPoint) - 1)*1000 + 520);
            }
            return flagPonts;
        }*/

    getJourneyInfo: function () {
        var isAssignedAllAtOnce = this.props.journeyData.toAssignModulesAtOnce();
        var isRigidJourney = this.props.journeyData.isRigidJourney();
        if (isAssignedAllAtOnce) {
            return S.getLocaleText("skillDetailedView.journey.assignAllInfo");
        } else if (isRigidJourney) {
            return S.getLocaleText("skillDetailedView.journey.rigidInfo");
        } else {
            return S.getLocaleText("skillDetailedView.journey.flexibleInfo");
        }
        return "";
    },

    getModuleDetails: function (moduleId) {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.journey.fetchingDetailLabel")});
        var getSharedModule = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getSharedModuleForExploration/{0}".format(moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var moduleResponse = JSON.parse(response);
                if (moduleResponse.errorCode && moduleResponse.errorCode === Skilltron.model.skill.LearnerSkillModule.accessabilityErrorCodes.NOT_ACCESSIBLE) {
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("teamsView.accessabilityNoPermission"),
                        okButtonClickHandler: Utils.emptyFn
                    });
                } else {
                    var moduleData = new Skilltron.model.skill.SkillModule(moduleResponse.moduleData);
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: (
                            <SkilltronUI.util.LocalizedOverlay ctrCls={"module-detail-overlay"}>
                                <SkilltronUI.view.exploration.ModuleExplorationDetailedView moduleData={moduleData}
                                                                                            enrolledBatchId={(moduleData.batchInfo) ? moduleData.batchInfo.batchId : 0}
                                                                                            onPopupclose={Utils.emptyFn}
                                                                                            onModuleOpen={Utils.emptyFn}
                                                                                            isJourneyMode={true}
                                                                                            user={me.props.user}/>
                            </SkilltronUI.util.LocalizedOverlay>
                        )
                    });
                }

            }
        });
        getSharedModule.submitRequest();
    }
});
