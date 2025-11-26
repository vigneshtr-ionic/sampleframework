Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util")

SkilltronUI.util.ImaginarySeekbar = React.createClass({
    isDragging: false,

    propTypes: {
        interactiveQuestions: React.PropTypes.array,
        userSubmittedCorrectAnswers: React.PropTypes.array,
        totalDuration: React.PropTypes.number, // in milliseconds
        onQuestionMarkerSelection: React.PropTypes.func,
        onQuestionMarkerDragStop: React.PropTypes.func,
        editable: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            interactiveQuestions: [],
            userSubmittedCorrectAnswers: [],
            onQuestionMarkerDragStop: Utils.emptyFn,
            onQuestionMarkerSelection: Utils.emptyFn,
            totalDuration: 0,
            editable: false
        };
    },

    getInitialState: function () {
        return {
            seekbarWidth: 0,
            x: 0
        };
    },

    componentDidMount: function () {
        var seekbarWidth = this.refs.seekbarImaginary.getBoundingClientRect().width;
        this.setState({
            seekbarWidth: seekbarWidth
        });
    },

    render: function () {
        var questionMarkers = [];
        this.props.interactiveQuestions.forEach(function (question) {
            var that = this;
            var questionLocation = question.timeToProjectQuestion,
                key = "{0}-{1}".format(question.questionId, questionLocation),
                disabled = !this.props.editable && !this.props.userSubmittedCorrectAnswers.contains(questionLocation / 1000);
            questionMarkers.push(
                (this.props.editable) ?
                    <Draggable axis="x" bounds="parent" key={key}
                               position={{x:this.calculateMarkerPosition(questionLocation),y:0}}
                               onDrag={(function(e, ui) {return that.handleDrag(e, ui, question);})}
                               onStop={(function(e, ui) {return that.handleDragStop(e, ui, question);})}>
                        <div className="questions-icon ">
                            <div className="diamond-marker">
                                <AppButton clickHandler={this.triggerQuestionMarkerSelection}
                                           buttonIconCls="icon-question-timer-solid"
                                           buttonData={question.questionId}/>
                                <AppIcon iconCls="icon-diamond-marker"/>
                            </div>
                            <div className="display-time">{this.calculateTime(questionLocation)}</div>
                        </div>
                    </Draggable>
                    :
                    <div className={"questions-icon " +(disabled ? "disabled" : "")} key={key}
                         style={{left:this.calculateMarkerPosition(questionLocation)}}>
                        <div className="diamond-marker">
                            <AppButton clickHandler={this.triggerQuestionMarkerSelection}
                                       buttonIconCls="icon-question-timer-solid"
                                       buttonData={question.questionId} disabled={disabled}/>
                            <AppIcon iconCls="icon-diamond-marker"/>
                        </div>
                        <div className="display-time">{this.calculateTime(questionLocation)}</div>
                    </div>);
        },this);
        return (
            <div className="seekbar-full-length">
                <div className="seekbar-imaginary" id="seekbar-imaginary" ref="seekbarImaginary">
                    {
                        (this.props.totalDuration > 0) && questionMarkers
                    }
                </div>
            </div>
        );
    },

    triggerQuestionMarkerSelection: function (e, questionId) {
        // if (this.isDragging) {
        //     return;
        // }
        this.props.onQuestionMarkerSelection(questionId);
    },

    calculateMarkerPosition: function (markerLocation) {
        // if(this.refs.seekbarImaginary){
        //     this.state.seekbarWidth = this.refs.seekbarImaginary.getBoundingClientRect().width;
        // }
        if(Skilltron.app.AppHelper.isRtl()){
            markerLocation -= this.state.x; // For continuous UI update
        }else{
            markerLocation += this.state.x; // For continuous UI update
        }
        var markerPosition = this.state.seekbarWidth * markerLocation / this.props.totalDuration;
        if(Skilltron.app.AppHelper.isRtl()){
            return -1 * markerPosition;
        }
        return markerPosition;
    },

    handleDrag: function (e, ui, question) {
        this.isDragging = true;
        var x = this.state.x,updatedX;
        if(Skilltron.app.AppHelper.isRtl()){
            updatedX = x - ui.deltaX;
        }else{
            updatedX = x + ui.deltaX;
        }
        this.setState({
            x: updatedX
        });
    },

    handleDragStop: function (e, ui, question) {
        if (!this.isDragging) {
            return;
        }
        //listener is invoked in case of touch also
        if (this.state.x != 0) {
            var deltaTimeInMs = this.state.x * this.props.totalDuration / this.state.seekbarWidth;
            this.setState({
                x: 0
            }, function () {
                this.isDragging = false;
                this.props.onQuestionMarkerDragStop(question.questionId, deltaTimeInMs);
            });
        }
    },

    calculateTime: function (questionLocation) {
        var deltaTimeInMs = this.state.x * this.props.totalDuration / this.state.seekbarWidth;
        var time = moment("2015-01-01").startOf('day')
            .milliseconds(deltaTimeInMs + questionLocation)
            .format('mm:ss');
        return time;
    }

});
