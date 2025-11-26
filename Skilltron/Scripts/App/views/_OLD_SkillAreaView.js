// UI component for displaying Learner Skill Area details

var SkillareaHighlights = React.createClass({
    render: function () {
        var toRender;
        if (this.props.details._fetching === true) {
            toRender = <div className="text-center center-message">Loading details...</div>;
        } else if (this.props.details) {
            var counts = this.props.details.counts;
            var newLikesAndCommentsCount = 0, newLikesAndCommentsCaption = '', hiddenCls = '';
            if (counts.newLikes > 0 && counts.newComments > 0) {
                newLikesAndCommentsCount = counts.newLikes + counts.newComments;
                newLikesAndCommentsCaption = "New likes and comments on your Buzz";
            } else if (counts.newLikes > 0) {
                newLikesAndCommentsCount = counts.newLikes;
                newLikesAndCommentsCaption = "New likes on your Buzz";
            } else if (counts.newComments > 0) {
                newLikesAndCommentsCount = counts.newComments;
                newLikesAndCommentsCaption = "New comments on your Buzz";
            } else {
                hiddenCls = 'hidden';
            }

            toRender =
                <div className="detailed-sidebar">
                    <div className="text-center sidebar-caption">{this.props.details.name}</div>
                    <img className="sidebar-thumbnail" src={this.props.details.thumbnail} />
                    <UserMetricItem name="Unread Modules" value={counts.unreadModules} metricIconCls="unread-modules" keyValue={1}/>
                    <UserMetricItem name="New Articles on Buzz" value={counts.newBuzzArticles} metricIconCls="new-articles" keyValue={2}/>
                    <UserMetricItem name={newLikesAndCommentsCaption} value={newLikesAndCommentsCount} metricIconCls="new-comments-likes" keyValue={3}/>
                    <PeerBenchmarkWidget peersAheadCount={counts.aheadPeers} peersCount={counts.totalPeers}  />
                </div>;
        } else {
            toRender = <div className="text-center center-message">Details not found!</div>;
        }

        return (
            toRender
        );
    }
});

var StatsItem = React.createClass({
    render: function () {
        return (
            <div className={(this.props.clickable === true ? "clickable " : "") + (this.props.cls || "") + " stats-item"}>
                <AppIcon iconCls={this.props.iconCls} />
                <div className="item-text">{this.props.text}</div>
            </div>);
    }
});

var SelfPacedModuleItem = React.createClass({
    navigateToActivities: function () {
        ReactMiniRouter.navigate(
            '/module/' + this.props.moduleData.skillareaId + '/' + this.props.moduleData.topicId + '/' + this.props.moduleData.moduleId);
    },

    render: function () {
        var dueDateMoment = moment(new Date(this.props.moduleData.dueDate));

        return (
            <div className="row module-info">
                <div className="module-detail-related">
                    <div className="module-name">{this.props.moduleData.name}</div>
                    <div className="module-author">{'by ' + this.props.moduleData.author}</div>
                    <AppButton buttonLabel={this.props.moduleData.activities.length + " Activities"} buttonCls="main-action-button" clickHandler={this.navigateToActivities}/>
                </div>
                <div className="module-stats">
                    <StatsItem iconCls="time-duration-icon" text={"Takes " + Math.floor(this.props.moduleData.estimatedCompletionTime / 1000 / 60) + " minutes"} />
                    <StatsItem iconCls="calendar-icon" text={"To be completed " + dueDateMoment.fromNow()} />
                    <StatsItem cls="comments" iconCls="comments-icon" text="5 Comments" clickable={true}/>
                </div>
                <AppButton buttonLabel={this.props.moduleData.activities.length + " Activities"} buttonCls="hidden-xs main-action-button" clickHandler={this.navigateToActivities}/>
            </div>
        );
    }
});

var LiveInteractionModuleItem = React.createClass({
    render: function () {
        var scheduledDateMoment = moment(new Date(this.props.moduleData.scheduledDate));

        return (
            <div className="row module-info">
                <div className="module-detail-related">
                    <div className="module-name">{this.props.moduleData.name}</div>
                    <div className="module-author">{'by ' + this.props.moduleData.author}</div>
                    <AppButton buttonLabel="Join Now" buttonCls="main-action-button"/>
                </div>
                <div className="module-stats">
                    <StatsItem iconCls="time-duration-icon" text={"Takes " + Math.floor(this.props.moduleData.estimatedCompletionTime / 1000 / 60) + " minutes"} />
                    <StatsItem iconCls="calendar-icon" text={"Scheduled for " + scheduledDateMoment.format('MMM D')} />
                </div>
                <AppButton buttonLabel="Join Now" buttonCls="hidden-xs main-action-button"/>
            </div>
        );
    }
});

var MoocModuleItem = React.createClass({
    render: function () {
        var dueDateMoment = moment(new Date(this.props.moduleData.dueDate));
        return (
            <div className="row module-info">
                <div className="col-sm-8 module-detail-related">
                    <div className="module-name">{this.props.moduleData.name}</div>
                    <div className="module-author">{'by ' + this.props.moduleData.author}</div>
                </div>
                <div className="col-sm-4 module-action-related">
                    <StatsItem iconCls="time-duration-icon" text={"Takes " + Math.floor(this.props.moduleData.estimatedCompletionTime / 1000 / 60) + " minutes"} />
                    <StatsItem iconCls="calendar-icon" text={"To be completed " + dueDateMoment.fromNow()} />
                    <AppButton buttonLabel="Visit MOOC" buttonCls="pull-right comments-button" />
                </div>
            </div>
        );
    }
});

var SkillAreaTopicsListing = React.createClass({
    getModuleTypeMeta: function (moduleItem) {
        var label, iconCls, detailsHtml;
        switch (moduleItem.moduleType) {
            case 1: // Self-paced
                label = "Self-Paced";
                iconCls = "module-type-self-paced";
                detailsHtml = <SelfPacedModuleItem moduleData={moduleItem} />;
                break;

            case 2: // Live Class
                label = "Live Interaction";
                iconCls = "module-type-live-class";
                detailsHtml = <LiveInteractionModuleItem moduleData={moduleItem} />;
                break;

            case 3: // MOOC
                label = "MOOC";
                iconCls = "module-type-mooc";
                detailsHtml = <MoocModuleItem moduleData={moduleItem}/>;
                break;

            default:
                label = "Unknown";
                iconCls = "activity-type-unknown";
                detailsHtml = (
                    <div className="row module-info">
                        <div className="col-sm-8 module-detail-related">
                            <div className="module-name">{moduleItem.name}</div>
                        </div>
                        <div className="col-sm-4 module-action-related">
                            <AppButton buttonLabel="Take me there" buttonCls="pull-right comments-button" />
                        </div>
                    </div>
                );
                break;
        }

        return {
            label: label,
            iconCls: iconCls,
            details: detailsHtml
        }
    },

    getModulesHtml: function (topicId, moduleItems) {
        var modulesHtml = [];
        moduleItems.forEach(function (moduleItem, j) {
            // Setting the SkillareaId and TopicId on each moduleitem
            moduleItem.skillareaId = this.props.skillareaId;
            moduleItem.topicId = topicId;

            var moduleTypeMeta = this.getModuleTypeMeta(moduleItem);

            modulesHtml.push(
                <div className="row module-details" key={j + 1}>
                    <div className="hidden-xs module-type-info text-center">
                        <AppIcon iconCls={"module-type-icon " + moduleTypeMeta.iconCls} />
                        <div className="module-type-label text-uppercase">{moduleTypeMeta.label}</div>
                    </div>
                    {moduleTypeMeta.details}
                </div>
            );
        }, this);
        return modulesHtml;
    },

    render: function () {
        console.log("Rendering topics listing");

        var topics = [];
        this.props.topics.forEach(function (item, i) {
            topics.push(
                <li className="modules-listing-style" key={i + 1}>
                    <div className="module-topic">
                        <span className="module-topic-label">{item.topicName}</span>
                        <AppButton buttonLabel="View Buzz" buttonCls="hidden-xs pull-right view-buzz-button" />
                    </div>
                    {this.getModulesHtml(item.topicId, item.modules)}
                </li>);
        }, this);

        return (
            <ul className={(this.props.ctrCls || "") + " skillarea-topics-modules"}>
                {topics}
            </ul>);
    }
});

var SkillAreaTopicsTab = React.createClass({
    render: function () {
        console.log("Rendering topics tab");

        var tabContentHtml;
        if (this.props.topics._fetching === true) {
            tabContentHtml = <div className="text-center center-message">Loading Modules...</div>;
        } else if (this.props.topics && this.props.topics.length > 0) {
            var moduleFilterItems = [
                {name: 'Unfinished Modules', active: true},
                {name: 'Completed Modules', active: false},
                {name: 'All Modules', active: false}
            ];
            tabContentHtml =
                <div id="modules-container" className="modules-container">
                    <div className="about-modules">
                        Each module under a topic, is a sequence of learning activities designed by your skill master, usually meant to
                        be consumed
                        within 30 min, that concludes with a “driving test” assessment.
                    </div>
                    <div className="container-fluid modules-list-container">
                        <div className="row">
                            <div className="hidden-xs hidden-sm col-md-2">
                                <FilterHelper filterItems={moduleFilterItems}/>
                            </div>
                            <SkillAreaTopicsListing ctrCls="col-xs-12 col-md-10 modules-list-container" skillareaId={this.props.skillareaId} topics={this.props.topics}/>
                        </div>
                    </div>
                </div>;
        } else {
            tabContentHtml = <div className="text-center center-message">No Topics found!</div>;
        }

        return tabContentHtml;
    }
});

var SkillAreaBuzzListing = React.createClass({
    render: function () {
        console.log("Rendering Buzz listing");

        var getContentPreview = function (item) {
            var contentPreviewHtml = "";
            if (item.postType === 2) {
                var url = "https://www.youtube.com/embed/" + item.youtubeVideoId + "?rel=0";
                contentPreviewHtml = (
                    <iframe className="buzz-article-youtube-preview" src={url} frameBorder="0" allowfullscreen></iframe>
                );
            }
            return contentPreviewHtml;
        };

        var buzzArticles = [];
        this.props.buzzPosts.forEach(function (item, i) {
            buzzArticles.push(
                <li className="skillarea-buzz-article clearfix" key={i + 1}>
                    <img src={item.userProfileImage} className="img-circle user-thumbnail" alt={item.author}/>
                    <div className="buzz-article-details">
                        <div className="buzz-article-name">{item.name}</div>
                        <div className="buzz-article-author">{'by ' + item.author}</div>
                        <div className="buzz-article-description">{item.description}</div>
                        <div className="buzz-article-content"><a href={item.content} target="#">{item.content}</a></div>
                        {getContentPreview(item)}
                        <div className="buzz-article-actions">
                            <StatsItem cls="likes" iconCls="likes-icon" text="10 Likes" clickable={true}/>
                            <StatsItem cls="comments" iconCls="comments-icon" text="17 Comments" clickable={true} />
                            <div className="skillarea-tag">
                                <span className="glyphicon glyphicon-tag skillarea-tag-icon"></span>{item.tags.join('')}
                            </div>
                        </div>
                    </div>
                </li>);
        });

        return (
            <ul className={(this.props.ctrCls || "") + " skillarea-buzz-articles"}>
                {buzzArticles}
            </ul>);
    }
});

var SkillAreaBuzzTab = React.createClass({
    render: function () {
        console.log("Rendering buzz tab");

        var tabContentHtml;
        if (this.props.buzzPosts._fetching === true) {
            tabContentHtml = <div className="text-center center-message">Loading Buzz...</div>;
        } else if (this.props.buzzPosts && this.props.buzzPosts.length > 0) {
            var buzzFilterItems = [
                { name: 'Today', active: true },
                { name: 'This Week', active: false },
                { name: 'This Month', active: false },
                { name: 'This Quarter', active: false },
                { name: 'This Year', active: false },
                { name: 'Last Year', active: false },
                { name: 'Even Earlier', active: false }
            ];
            tabContentHtml =
                <div id="buzz-container" className="container-fluid buzz-container">
                    <div className="row">
                        <div className="hidden-xs hidden-sm col-md-2">
                            <FilterHelper filterItems={buzzFilterItems} />
                        </div>
                        <SkillAreaBuzzListing ctrCls="col-xs-12 col-md-10" buzzPosts={this.props.buzzPosts} />
                    </div>
                </div>;
        } else {
            tabContentHtml = <div className="text-center center-message">No Buzz articles found!</div>;
        }

        return tabContentHtml;
    }
});

window.SkillAreaView = React.createClass({
    getInitialState: function() {
        return {
            details: { _fetching: true },
            topics: { _fetching: true },
            buzzPosts: { _fetching: true }
        };
    },

    componentDidMount: function () {
        var xhr = new XMLHttpRequest(), me = this;
        xhr.open('GET', 'Scripts/App/data/TestData.json', true);
        xhr.onreadystatechange = function(e) {
            if (this.readyState == 4 && this.status == 200) {
                var data = JSON.parse(this.responseText);
                var skillareaData = data.skillareas.find(function(s) {
                    return s.skillareaId == me.props.skillareaId;
                });

                if (!skillareaData) {
                    throw 'No skill area data found for skillareaId = ' + me.props.skillareaId + '. Check the URL!';
                }

                if (me.isMounted()) {
                    me.setState({
                        details: {
                            name: skillareaData.name,
                            thumbnail: skillareaData.thumbnail,
                            counts: skillareaData.counts
                        },
                        topics: skillareaData.topics,
                        buzzPosts: skillareaData.buzzPosts
                    });
                }
            }
        };
        xhr.send();
    },

    goBackHome: function () {
        ReactMiniRouter.navigate('');
    },

	render: function () {
        var skillareaPageTabs = [
            { name: 'Modules', url: '/skillarea/' + this.props.skillareaId + '/modules', iconCls: 'modulesTab', active: this.props.tab === 1 },
            { name: 'Buzz', url: '/skillarea/' + this.props.skillareaId + '/buzz', iconCls: 'buzzTab', active: this.props.tab === 2 }
        ];

	    return (
            <div className="row">
                <div className="hidden-xs hidden-sm col-md-3">
                    <SkillareaHighlights details={this.state.details} />
                </div>
                <div className="col-sm-12 col-md-9">
                    <div className="skillarea-main-ctr">
                        <TabbedComponent tabs={skillareaPageTabs} />
                        { this.props.tab === 1 ?
                            <SkillAreaTopicsTab skillareaId={this.props.skillareaId} topics={this.state.topics} /> :
                            <SkillAreaBuzzTab buzzPosts={this.state.buzzPosts} /> }
                        <div className="button-container text-center">
                            <AppButton buttonLabel="Go Back Home" buttonCls="home-button-icon" clickHandler={this.goBackHome}/>
                        </div>
                    </div>
                </div>
            </div>
    	);
	}
});