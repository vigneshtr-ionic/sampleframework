Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.LaunchCountSetting = React.createClass({
    getInitialState: function () {
        var settingValue = this.props.quizSettings.getSettingValue(Skilltron.model.quiz.QuizSettings.Categories.LAUNCH_COUNT);
        console.log("getInitialState() -> launchType: {0}, launchCount: {1}".format(settingValue.type, settingValue.value));
        return {
            dropdownShown: false,
            launchType: settingValue.type,
            launchCount: settingValue.value
        };
    },

    getLaunchCountValue: function () {
        var newValue = parseInt(this.refs.launchCountValueInput.value);
        if (newValue < 0 && newValue > this.props.totalQuestionCount) {
            return;
        }
        this.setState({
            launchCount: newValue
        }, function () {
            this.propagateSettingChange();
        });
    },

    changeLaunchType: function (e) {
        e.stopPropagation();

        var newType = e.target.innerText;
        this.setState({
            launchType: newType,
            dropdownShown: false
        }, function () {
            this.propagateSettingChange();
        });
    },

    propagateSettingChange: function () {
        var settingValue = {
            type: this.state.launchType,
            value: this.state.launchCount
        };
        this.props.onQuizSettingsChange(Skilltron.model.quiz.QuizSettings.Categories.LAUNCH_COUNT, settingValue);
    },

    showDropdown: function () {
        this.setState({
            dropdownShown: !this.state.dropdownShown
        });
    },

    render : function () {
        var unit = this.state.launchCount === 1 ? "question" : "questions";

        var toRender;
        if (this.props.readonly) {
            var launchCountText = this.state.launchType === "any" ? (this.state.launchCount + " ") : "";
            toRender = (
                <li className="quiz-setting-item">
                    <span className="setting-text">{"- Launch {0} {1}{2}".format(this.state.launchType, launchCountText, unit)}</span>
                </li>);
        } else {
            toRender = (
                <li className="quiz-setting-item">
                    <span className="setting-text">- Launch</span>
                    <div className="dropdown">
                        <AppButton buttonLabel={this.state.launchType} clickHandler={this.showDropdown}>
                            <span className="caret"></span>
                        </AppButton>
                        <ul className={"dropdown-items " + (this.state.dropdownShown ? "show" : "hide")}>
                            <li onClick={this.changeLaunchType}>all</li>
                            <li onClick={this.changeLaunchType}>any</li>
                        </ul>
                    </div>
                    { this.state.launchType === "all" ? "" :
                        <input type="number" ref="launchCountValueInput" value={this.state.launchCount}
                               onChange={this.getLaunchCountValue}/>
                    }
                    <span className="setting-text">{unit}</span>
                </li>);
        }

        return toRender;
    }
});

SkilltronUI.view.quiz.AnswerTimingSetting = React.createClass({
    getInitialState: function () {
        var settingValue = this.props.quizSettings.getSettingValue(Skilltron.model.quiz.QuizSettings.Categories.ANSWER_TIMING);
        console.log("getInitialState() -> timingType: {0}, timingValuea: {1}".format(settingValue.type, settingValue.value));
        return {
            dropdownShown: false,
            timingType: settingValue.type,
            timingValue: settingValue.value
        };
    },

    getTimingValue: function () {
        var newValue = parseInt(this.refs.timingValueInput.value);
        if (newValue < 0) {
            return;
        }
        this.setState({
            timingValue: newValue
        }, function () {
            this.propagateSettingChange();
        });
    },

    changeTimingType: function (e) {
        e.stopPropagation();

        var newType = e.target.innerText;
        this.setState({
            timingType: newType,
            dropdownShown: false
        }, function () {
            this.propagateSettingChange();
        });
    },

    propagateSettingChange: function () {
        var settingValue = {
            type: this.state.timingType,
            value: this.state.timingValue
        };
        this.props.onQuizSettingsChange(Skilltron.model.quiz.QuizSettings.Categories.ANSWER_TIMING, settingValue);
    },

    showDropdown: function () {
        this.setState({
            dropdownShown: !this.state.dropdownShown
        });
    },

    render : function () {
        var timeUnit = (this.state.timingValue === 1) ? "minute" : "minutes";

        var toRender;
        if (this.props.readonly) {
            toRender = (
                <li className="quiz-setting-item">
                    <span className="setting-text">{"- Allow {0} {1} {2}".format(this.state.timingValue, timeUnit, this.state.timingType)}</span>
                </li>);
        } else {
            toRender = (
                <li className="quiz-setting-item">
                    <span className="setting-text">- Allow</span>
                    <input type="number" ref="timingValueInput" value={this.state.timingValue} onChange={this.getTimingValue}/>
                    <span className="setting-text" key="time-unit">{timeUnit}</span>
                    <div className="dropdown">
                        <AppButton buttonLabel={this.state.timingType} clickHandler={this.showDropdown} >
                            <span className="caret"></span>
                        </AppButton>
                        <ul className={"dropdown-items " + (this.state.dropdownShown ? "show" : "hide")}>
                            <li onClick={this.changeTimingType}>for the quiz</li>
                            <li onClick={this.changeTimingType}>per question</li>
                        </ul>
                    </div>
                </li>);
        }

        return toRender
    }
});

SkilltronUI.view.quiz.QuizSettingsDisplay = React.createClass({
    render: function () {
        return (
            <ul className="quiz-settings-ctr">
                <SkilltronUI.view.quiz.LaunchCountSetting quizSettings={this.props.quizSettings}
                                                          readonly={this.props.readonly}
                                                          totalQuestionCount={this.props.totalQuestionCount}
                                                          onQuizSettingsChange={this.props.onQuizSettingsChange}/>
                <SkilltronUI.view.quiz.AnswerTimingSetting quizSettings={this.props.quizSettings}
                                                           readonly={this.props.readonly}
                                                           onQuizSettingsChange={this.props.onQuizSettingsChange}/>
            </ul>
        );
    }
});