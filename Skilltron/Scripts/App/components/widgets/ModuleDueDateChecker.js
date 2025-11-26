import React, { Component } from "react";
class ModuleDueDateChecker extends Component {

  componentDidMount() {
    this.intervalId = setInterval(() => {
      this.checkDueCondition();
    }, 2000);
  }

  componentWillUnmount() {
    clearInterval(this.intervalId);
  }

  checkDueCondition = () => {
    let due = moment(this.props.completionDueDate),todayMoment = moment();
    if (moment(due).isBefore(todayMoment)) {
        this.props.onDueDatePassed();
    }
  }

  render() {
    return <div className="due-date-checker" />;
  }
}


ModuleDueDateChecker.defaultProps = {
    completionDueDate: null,
    onDueDatePassed: Utils.emptyFn,
    isDueLockNeeded: false
};

export default ModuleDueDateChecker;

