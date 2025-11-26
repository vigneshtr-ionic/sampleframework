import React, { Component } from 'react';
import timerEventEmitter from '../../helpers/Learner/TimerEventEmitter';

const withImpersonatedUserTimer = (WrappedComponent) => {
  return class extends Component {
    constructor(props) {
      super(props);
      this.state = {
        remainingDuration: null,
      };
    }

    handleTimerValueChange = (timerValue) => {
      this.setState({ remainingDuration: timerValue });
    };

    componentDidMount() {
      timerEventEmitter.subscribe(this.handleTimerValueChange);
    }

    componentWillUnmount() {
      timerEventEmitter.unsubscribe(this.handleTimerValueChange);
    }

    render() {
      return (
        <WrappedComponent
          {...this.props}
          remainingDuration={this.state.remainingDuration}
        />
      );
    }
  };
};

export default withImpersonatedUserTimer;