Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.ParticipantQuestionNavigator = React.createClass({

    propTypes: {
        allowOnlyForwardNavigation: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            allowOnlyForwardNavigation: false
        }
    },

    getInitialState: function () {
        return {
            scrollPosition: 0,
            enableScroll: false
        };
    },

    componentWillMount: function () {
        var navWrapper = document.querySelector(".participant-question-navigator-box");
        this.setState({
            scrollPosition: navWrapper ? navWrapper.scrollLeft : 0
        });
    },

    componentDidMount: function () {
        window.addEventListener("resize", this.checkAndEnableScroller, false);
        this.checkAndEnableScroller();
    },

    componentWillUnmount: function () {
        window.removeEventListener("resize", this.checkAndEnableScroller, false);
    },

    componentDidUpdate: function () {
        var elementToFocus = document.querySelector(".participant-question-navigator .current-question");
        var navWrapper = this.refs.navWrapper;
        navWrapper.scrollLeft = this.state.scrollPosition;

        var elementToFocusBounds = elementToFocus.getBoundingClientRect();
        var navWrapperBounds = navWrapper.getBoundingClientRect();
        var numBoxBounds = this.refs.numBox.getBoundingClientRect();
        if (elementToFocusBounds.left < navWrapperBounds.left ||
            (elementToFocusBounds.left + numBoxBounds.width) > (navWrapperBounds.left + navWrapperBounds.width)) {
            navWrapper.scrollLeft = this.state.scrollPosition + elementToFocusBounds.left - navWrapperBounds.left;
        }
    },

    render: function () {
        var questionNumbers = [];
        var mobileNavCls = ((Heuristix.support.isMobilePhone() || Heuristix.support.isTablet()) &&
            (this.props.questions.length > 25)) ? "mobile-navigator" : ""; // checking questions length to make max three lines in mobile devices, > 3 will become single scrollable

        this.props.questions.forEach(function (questionAnswer, i) {
            var cls = "serial-number {0}".format(questionAnswer.isAnswered() ? "answered" : "unanswered");
            var isNavigationDisabled = false;
            if(this.props.allowOnlyForwardNavigation && !this.props.showCorrectness){
                isNavigationDisabled = true;
            }
            else if(this.props.isNavigationDisabledForUnAnswered) {
                if(!questionAnswer.isAnswered()) {
                    if(i!== 0) {
                        if (!this.props.questions[i - 1].isAnswerSaved()) {
                            isNavigationDisabled = true;
                        }
                    } else {
                        isNavigationDisabled = true;
                    }
                }
            }
            if (this.props.currentQuestionNumber === i + 1) {
                cls += " current-question";
            }

            var number = i + 1;
            if (this.props.showCorrectness) {
                questionNumbers.push(
                    <div ref="numBox" className={cls} key={i} onClick={ !isNavigationDisabled ? this.navigateToQuestion : Utils.emptyFn}
                         data-questionnumber={number}>
                        <span className="serial-number-text">{number}</span>
                        <AppIcon iconCls={questionAnswer.getCorrectnessIconClass()}/>
                    </div>);
            } else {
                questionNumbers.push(
                    <div ref="numBox" className={cls} key={i} onClick={ !isNavigationDisabled ? this.navigateToQuestion : Utils.emptyFn}
                         data-questionnumber={number}>
                        <span className="serial-number-text">{number}</span>
                    </div>);
            }
        }, this);

        var questionIndicator = "", leftArrow = "", rightArrow = "", desktopNavClass = "";
        if (Heuristix.support.isMobilePhone() || Heuristix.support.isTablet()) {
            questionIndicator = (
                <span className="question-index-display text-uppercase">
                    {"{0} {1} {2} {3}".format(S.getLocaleText("common.question"), this.props.currentQuestionNumber, S.getLocaleText("common.of"), this.props.questions.length)}
                </span>);
        } else {
            questionIndicator = (
                <span className="question-index-display text-uppercase">
                    {"{0}".format(S.getLocaleText("common.question"))}
                    <SkilltronUI.util.ActionInput min={1} max={this.props.questions.length} allowOnlyNumbers={true}
                                                  ctrCls="question-index" onChange={this.validateInput}
                                                  onBlur={this.changeQuestion} onEnter={this.changeQuestion}
                                                  value={this.props.currentQuestionNumber}
                                                  readonly={this.props.isNavigationDisabledForUnAnswered}
                                                  ref="questionNumberRef"/>
                    {"{1} {2}".format(S.getLocaleText("common.of"), this.props.questions.length)}
                </span>);
            if (this.state.enableScroll) {
                leftArrow = <AppButton buttonIconCls="icon-previous" clickHandler={this.scrollToLeft}/>;
                rightArrow = <AppButton buttonIconCls="icon-next" clickHandler={this.scrollToRight}/>;
            }
            desktopNavClass = "hide-scroller";
        }

        return (
            <div className="participant-question-navigator-cover" ref="navEle">
                <div className={"participant-question-navigator text-center " + mobileNavCls}>
                    {leftArrow}
                    <div ref="navWrapper" className={"participant-question-navigator-box " + desktopNavClass}>
                        {questionNumbers}
                    </div>
                    {rightArrow}
                </div>
                {questionIndicator}
            </div>
        );
    },

    validateInput: function (value) {
        if (value < 1) {
            this.refs.questionNumberRef.setState({value: 1});
        } else if (value > this.props.questions.length) {
            this.refs.questionNumberRef.setState({value: this.props.questions.length});
        }
    },

    checkAndEnableScroller: function (e) {
        var toEnableScroll = this.refs.navWrapper.getBoundingClientRect().width < this.refs.navWrapper.scrollWidth;
        if (this.state.enableScroll !== toEnableScroll) {
            this.setState({
                enableScroll: toEnableScroll
            });
        }
    },

    navigateToQuestion: function (e) {
        var questionNumber = parseInt(e.currentTarget.getAttribute("data-questionnumber"));
        this.props.onQuestionNavigation(questionNumber);
    },

    changeQuestion: function (value) {
        this.props.onQuestionNavigation(value);
    },

    scrollToRight: function (e) {
        this.refs.navWrapper.scrollLeft = this.refs.navWrapper.scrollLeft +
            (this.refs.navWrapper.getBoundingClientRect().width - this.refs.numBox.getBoundingClientRect().width);
    },

    scrollToLeft: function (e) {
        this.refs.navWrapper.scrollLeft = this.refs.navWrapper.scrollLeft -
            (this.refs.navWrapper.getBoundingClientRect().width - this.refs.numBox.getBoundingClientRect().width);
    }
});
