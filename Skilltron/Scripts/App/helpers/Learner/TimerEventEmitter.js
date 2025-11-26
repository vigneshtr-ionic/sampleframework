class TimerEventEmitter {
    constructor() {
      this.observers = [];
    }
  
    subscribe(observer) {
      this.observers.push(observer);
    }
  
    unsubscribe(observer) {
      this.observers = this.observers.filter((obs) => obs !== observer);
    }
  
    emit(timerValue) {
      this.observers.forEach((obs) => obs && obs(timerValue));
    }
  }
  
  const timerEventEmitter = new TimerEventEmitter();
  export default timerEventEmitter;