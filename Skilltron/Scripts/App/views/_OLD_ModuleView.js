var ModuleHighlights = React.createClass({
	render: function () {
		var toRender;
		if (this.props.details._fetching === true) {
			toRender = <div className="text-center center-message">Loading details...</div>;
		} else if (this.props.details) {
			var counts = this.props.details.counts;
            var dueDateMoment = moment(new Date(this.props.details.dueDate));

			toRender =
				<div className="detailed-sidebar">
					<div className="text-center sidebar-caption">{this.props.details.skillareaName}</div>
					<img className="sidebar-thumbnail" src={this.props.details.skillareaThumbnail} />
                    <div className="user-metric text-center module-details">
                        <div className="module-name">{this.props.details.moduleName}</div>
                        <div className="module-author">by {this.props.details.moduleAuthor}</div>
                    </div>
					<UserMetricItem name={["peers have", <br/>, "completed"]} value={counts.completedPeers + " / " + counts.totalPeers} metricIconCls="completed-peer-count" keyValue={1}/>
					<UserMetricItem name={["more days", <br/>, "remaining"]} value={dueDateMoment.diff(moment(), 'days')} metricIconCls="time-remaining" keyValue={2}/>
				</div>;
		} else {
			toRender = <div className="text-center center-message">Details not found!</div>;
		}

		return (
			toRender
		);
	}
});

var ActivitySummary = React.createClass({
    navigateBackToSkillarea: function () {
        ReactMiniRouter.navigate('/skillarea/' + this.props.skillareaId);
    },

    render: function () {
        return (
            <div className="row activity-summary">
                <div className="col-xs-6">
                    <div className="text-capitalize">
                        <span className="pull-left activity-count text-center">{this.props.activityCount}</span>
                        <span className="activity-label">Activities</span>
                    </div>
                </div>
                <div className="col-xs-6">
                    <AppButton buttonLabel="" buttonCls="pull-right close-button" clickHandler={this.navigateBackToSkillarea}/>
                </div>
            </div>
        );
    }
});

var ModuleActivityListing = React.createClass({
    openActivity: function (e, activity) {
        // Create Local storage properties for LearnTron 7
        var encodedLtPacketStr = btoa(JSON.stringify({
            userName: "learner2",
            password: "accenture",
            clientShortName: "accenture"
        }));

        // Take the user to LearnTron 7
        window.open("http://eng.learntron.net/UnioPlus/?u=" + encodedLtPacketStr + "#activity/" + activity.activityId);
    },

    getActivityTypeMeta: function (activityType) {
        var label, iconCls, unit, isSelfPaced = true;
        switch (activityType) {
            /* case 0: // Live Class
                label = "Live Class";
                iconCls = "activity-type-live-class";
                unit = "Minutes";
                isSelfPaced = false;
                break; */
            case 1: // Digital Whiteboard / Static File
                label = "Document";
                iconCls = "activity-type-document";
                unit = "Pages";
                break;
            case 3: // Quiz
                label = "Quiz";
                iconCls = "activity-type-quiz";
                unit = "Questions";
                break;
            case 8: // Digital Whiteboard / Static File
                label = "Video";
                iconCls = "activity-type-video";
                unit = "Minutes";
                break;
            default: // Digital Whiteboard / Static File
                label = "Unknown";
                iconCls = "activity-type-unknown";
                unit = "Units";
                break;
        }

        return {
            label: label,
            iconCls: iconCls,
            volumeUnit: unit,
            isSelfPaced: isSelfPaced
        }
    },

    render: function () {
        console.log("Rendering Module Activities tab");

        var tabContentHtml;
        if (this.props.activityData._fetching === true) {
            tabContentHtml = <div className="text-center center-message">Loading Activities...</div>;
        } else if (this.props.activityData && this.props.activityData.activities.length > 0) {
            var activitiesHtml = [];
            this.props.activityData.activities.forEach(function (item, i) {
                var activityTypeMeta = this.getActivityTypeMeta(item.activityType);
                activitiesHtml.push(
                    <li className="row activity-item" key={i + 1}>
                        <div className="activity-type-info clearfix">
                            <div className={"activity-type-icon " + activityTypeMeta.iconCls}/>
                            <div className="activity-type-label text-uppercase">{activityTypeMeta.label}</div>
                            <AppIcon iconCls={"visible-xs-inline-block " + (item.completed === true ? "checked" : "hide")} />
                        </div>
                        <div className="activity-info">
                            <div>{item.description}</div>
                            <div className="activity-stats">
                                <div className="activity-volume pull-left">
                                    <span className="activity-volume-number">{item.activityVolume}</span>
                                    <span className="text-uppercase activity-volume-unit-text">{activityTypeMeta.volumeUnit}</span>
                                </div>
                                <AppButton buttonLabel={item.completed === true ? "Visit" : "Initiate"} buttonCls=""
                                           clickHandler={this.openActivity}
                                           buttonData={{ activityId: item.activityId }}/>
                                <AppIcon iconCls={"hidden-xs " + (item.completed === true ? "checked" : "hide")} />
                            </div>
                        </div>
                    </li>);
            }, this);

            tabContentHtml =
                <div id="activities-container" className="activities-container">
                    <div className="container-fluid">
                        <ActivitySummary skillareaId={this.props.activityData.skillareaId} activityCount={this.props.activityData.activities.length} />
                        <div className="row">
                            <ul className="activity-items-list col-xs-12 col-md-10 col-md-offset-1 col-lg-8 col-lg-offset-2">
                                {activitiesHtml}
                            </ul>
                        </div>
                    </div>
                </div>;
        } else {
            tabContentHtml = <div className="text-center center-message">No Activities found!</div>;
        }

        return tabContentHtml;
    }
});

window.ModuleView = React.createClass({
    getInitialState: function() {
        return {
            details: { _fetching: true },
            activityData: { _fetching: true }
        };
    },

    componentDidMount: function () {
        var xhr = new XMLHttpRequest(), me = this;
        xhr.open('GET', 'Scripts/App/data/TestData.json', true);
        xhr.onreadystatechange = function(e) {
            if (this.readyState == 4 && this.status == 200) {
                var data = JSON.parse(this.responseText), skillareaData, moduleData;

                // Check for data correctness
                var skillareaData =  data.skillareas.find(function (skillarea) {
                    return skillarea.skillareaId == me.props.skillareaId;
                });
                if (!skillareaData) {
                    throw 'No skillarea data found for skillareaId = ' + me.props.skillareaId + '. Check your URL!';
                }

                var topicData =  skillareaData.topics.find(function (topic) {
                    return topic.topicId == me.props.topicId;
                });
                if (!topicData) {
                    throw 'No topic data found for topicId = ' + me.props.topicId + '. Check your URL!';
                }

                var moduleData = topicData.modules.find(function(module) {
                    return module.moduleId == me.props.moduleId;
                });
                if (!moduleData) {
                    throw 'No module data found for module Id = ' + me.props.moduleId + '. Check your URL!';
                }

                // Proceed to update the state
                if (me.isMounted()) {
                    me.setState({
                        details: {
                            skillareaName: skillareaData.name,
                            skillareaThumbnail: skillareaData.thumbnail,
                            moduleName: moduleData.name,
                            moduleAuthor: moduleData.author,
                            dueDate: moduleData.dueDate,
                            counts: moduleData.counts
                        },
                        activityData: {
                            skillareaId: me.props.skillareaId,
                            moduleName: moduleData.name,
                            activities: moduleData.activities
                        }
                    });
                }
            }
        };
        xhr.send();
    },

    render: function () {
		return (
            <div className="row">
                <div className="hidden-xs hidden-sm col-md-3">
                    <ModuleHighlights details={this.state.details} />
                </div>
                <div className="col-sm-12 col-md-9">
                    <div className="module-main-ctr">
                        <ModuleActivityListing activityData={this.state.activityData} />
                    </div>
                </div>
            </div>
		);
	}
});