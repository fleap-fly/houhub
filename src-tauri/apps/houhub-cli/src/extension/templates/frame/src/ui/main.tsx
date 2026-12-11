// The panel's page: React 19 with HouHub's own components
// (@fleap-fly/houhub-extension/ui), so it looks like the rest of HouHub.
// The build bundles this file and the CSS it imports into ui/main.html.
import { useEffect, useState } from "react"
import { createRoot } from "react-dom/client"
import {
  connect,
  type FrameClient,
  type FrameContext,
} from "@fleap-fly/houhub-extension/frame"
import {
  Button,
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
  Input,
  Label,
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from "@fleap-fly/houhub-extension/ui"
import "@fleap-fly/houhub-extension/ui/styles.css"
import "./main.css"

function App({ houhub }: { houhub: FrameClient }) {
  const [context, setContext] = useState<FrameContext>(houhub.context)
  const [name, setName] = useState("")
  const [tone, setTone] = useState("plain")
  const [answer, setAnswer] = useState<string | null>(null)
  const [busy, setBusy] = useState(false)

  // Theme, language, workspace and conversation changes arrive here; the
  // theme itself is already applied to the page.
  useEffect(() => {
    const subscription = houhub.onContext(setContext)
    return () => subscription.dispose()
  }, [houhub])

  async function greet() {
    setBusy(true)
    try {
      const text = await houhub.request<string>("greet", { name })
      setAnswer(tone === "loud" ? text.toUpperCase() : text)
    } catch (error) {
      setAnswer(error instanceof Error ? error.message : String(error))
    } finally {
      setBusy(false)
    }
  }

  return (
    <main className="page">
      <Card>
        <CardHeader>
          <CardTitle>{"{{title}}"}</CardTitle>
          <CardDescription>
            {context.workspace ? context.workspace.name : "No workspace"} ·{" "}
            {context.locale}
          </CardDescription>
        </CardHeader>
        <CardContent className="stack">
          <div className="fields">
            <div className="field">
              <Label htmlFor="name">Name</Label>
              <Input
                id="name"
                value={name}
                onChange={(event) => setName(event.target.value)}
              />
            </div>
            <div className="field">
              <Label htmlFor="tone">Tone</Label>
              <Select value={tone} onValueChange={setTone}>
                <SelectTrigger id="tone">
                  <SelectValue />
                </SelectTrigger>
                <SelectContent>
                  <SelectItem value="plain">Plain</SelectItem>
                  <SelectItem value="loud">Loud</SelectItem>
                </SelectContent>
              </Select>
            </div>
          </div>
          <div className="actions">
            <Button onClick={() => void greet()} disabled={busy}>
              Greet
            </Button>
          </div>
          {answer !== null && <p>{answer}</p>}
        </CardContent>
      </Card>
    </main>
  )
}

async function main(): Promise<void> {
  const houhub = await connect() // applies HouHub's theme, font and zoom to the page
  const root = document.getElementById("root")
  if (root) createRoot(root).render(<App houhub={houhub} />)
}

void main()
