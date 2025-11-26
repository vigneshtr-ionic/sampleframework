Utils.namespace("Skilltron.model");

Skilltron.model.LiveSessionCompletionStatus = {
	ATTENEDEDLIVE : 1,
	WATCHEDREPLAY : 2,
	ATTENEDEDLIVEANDWATCHEDREPLAY : 3,
	NOTATTENDEDBOTH : 4
};
module.exports = Skilltron.model.LiveSessionCompletionStatus;