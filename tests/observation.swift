import Observation

@Observable final class Model {
	var name = "a"
	var count = 0
}
let m = Model()
var fired = 0
withObservationTracking { _ = m.name } onChange: { fired += 1 }
m.count = 1
print(fired)
m.name = "b"
m.name = "c"
print(fired, m.name, m.count)
